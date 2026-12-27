-- 0002_auth.sql
-- Real authentication: hashed passwords, locked-down roles, server-side password checks.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------------------
-- Users (never readable through the REST API; only via SECURITY DEFINER functions)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.app_users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  username      text NOT NULL UNIQUE
                CHECK (username = lower(username) AND length(username) BETWEEN 3 AND 64),
  password_hash text NOT NULL,
  display_name  text NULL,
  email         text NULL,
  role          text NOT NULL DEFAULT 'admin',
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  last_login_at timestamptz NULL
);

ALTER TABLE public.app_users ADD COLUMN IF NOT EXISTS email text NULL;

ALTER TABLE public.app_users ENABLE ROW LEVEL SECURITY;   -- no policies = no direct access

DROP TRIGGER IF EXISTS set_app_users_updated_at ON public.app_users;
CREATE TRIGGER set_app_users_updated_at
  BEFORE UPDATE ON public.app_users
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- ---------------------------------------------------------------------------
-- Helper: id of the user in the current request's JWT (PostgREST sets request.jwt.claims)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.current_app_user_id()
RETURNS uuid
LANGUAGE sql STABLE AS $$
  SELECT NULLIF(NULLIF(current_setting('request.jwt.claims', true), '')::json ->> 'sub', '')::uuid
$$;

-- ---------------------------------------------------------------------------
-- Login check. Called ONLY by the gateway (service_role). Returns 0 or 1 row.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.auth_verify_login(p_username text, p_password text)
RETURNS TABLE (user_id uuid, user_name text, user_display_name text, user_role text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  u public.app_users%ROWTYPE;
BEGIN
  SELECT * INTO u FROM public.app_users a WHERE a.username = lower(trim(p_username));

  IF NOT FOUND THEN
    -- burn the same CPU as a real check so unknown users aren't distinguishable by timing
    PERFORM crypt(coalesce(p_password, ''), gen_salt('bf', 12));
    RETURN;
  END IF;

  IF u.password_hash = crypt(coalesce(p_password, ''), u.password_hash) THEN
    UPDATE public.app_users a SET last_login_at = now() WHERE a.id = u.id;
    RETURN QUERY SELECT u.id, u.username, u.display_name, u.role;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------------
-- Re-check the logged-in user's password (replaces every hardcoded 'admin123')
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.verify_password(password text)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := public.current_app_user_id();
  h   text;
BEGIN
  IF uid IS NULL THEN
    RETURN false;
  END IF;
  SELECT a.password_hash INTO h FROM public.app_users a WHERE a.id = uid;
  IF h IS NULL THEN
    RETURN false;
  END IF;
  RETURN h = crypt(coalesce(password, ''), h);
END;
$$;

-- ---------------------------------------------------------------------------
-- Change the logged-in user's password
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.change_password(current_password text, new_password text)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := public.current_app_user_id();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;
  IF new_password IS NULL OR length(new_password) < 8 THEN
    RAISE EXCEPTION 'New password must be at least 8 characters' USING ERRCODE = '22023';
  END IF;
  IF new_password = current_password THEN
    RAISE EXCEPTION 'New password must be different from the current one' USING ERRCODE = '22023';
  END IF;
  IF NOT public.verify_password(current_password) THEN
    RETURN false;
  END IF;
  UPDATE public.app_users a
     SET password_hash = crypt(new_password, gen_salt('bf', 12))
   WHERE a.id = uid;
  RETURN true;
END;
$$;

-- ---------------------------------------------------------------------------
-- Read / update the logged-in user's own profile (never exposes password_hash)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_profile()
RETURNS TABLE (id uuid, username text, display_name text, email text, role text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := public.current_app_user_id();
BEGIN
  IF uid IS NULL THEN
    RETURN;
  END IF;
  RETURN QUERY
    SELECT a.id, a.username, a.display_name, a.email, a.role
    FROM public.app_users a
    WHERE a.id = uid;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_my_profile(p_display_name text, p_email text)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := public.current_app_user_id();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;
  UPDATE public.app_users a
     SET display_name = NULLIF(trim(coalesce(p_display_name, '')), ''),
         email        = NULLIF(trim(coalesce(p_email, '')), '')
   WHERE a.id = uid;
  RETURN true;
END;
$$;

-- ---------------------------------------------------------------------------
-- Delete student, now verified against the caller's real (hashed) password
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.delete_student_with_password(student_id uuid, admin_password text)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT public.verify_password(admin_password) THEN
    RETURN false;
  END IF;
  DELETE FROM public.students s WHERE s.id = delete_student_with_password.student_id;
  RETURN true;
END;
$$;

-- The plaintext shared password is gone for good
ALTER TABLE public.attendance_settings DROP COLUMN IF EXISTS password;

-- Seed default local administrator account on fresh installs (change password in Profile)
INSERT INTO public.app_users (username, password_hash, display_name, role)
VALUES ('admin', crypt('admin123', gen_salt('bf', 12)), 'Administrator', 'admin')
ON CONFLICT (username) DO NOTHING;

-- ---------------------------------------------------------------------------
-- Lock down privileges
-- ---------------------------------------------------------------------------
-- anonymous callers get nothing
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon;

-- nobody reads/writes users directly
REVOKE ALL ON public.app_users FROM PUBLIC, anon, authenticated, service_role;

-- functions are executable by nobody by default (Postgres grants EXECUTE to PUBLIC otherwise)
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon;

GRANT EXECUTE ON FUNCTION public.verify_password(text)                    TO authenticated;
GRANT EXECUTE ON FUNCTION public.change_password(text, text)              TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_profile()                         TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_my_profile(text, text)            TO authenticated;
GRANT EXECUTE ON FUNCTION public.delete_student_with_password(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.auth_verify_login(text, text)            TO service_role;
