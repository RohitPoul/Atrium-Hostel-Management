-- Full Local PostgreSQL + PostgREST Schema for Hostel Eye Attend
-- Reconstructed from all migrations and frontend TypeScript queries

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Create PostgREST roles matching Supabase conventions
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'anon') THEN
    CREATE ROLE anon NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'authenticated') THEN
    CREATE ROLE authenticated NOLOGIN;
  END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'service_role') THEN
    CREATE ROLE service_role NOLOGIN;
  END IF;
END
$$;

GRANT anon, authenticated, service_role TO postgres;

-- Generic updated_at trigger helper
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 1. Buildings
CREATE TABLE IF NOT EXISTS public.buildings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

DROP TRIGGER IF EXISTS set_buildings_updated_at ON public.buildings;
CREATE TRIGGER set_buildings_updated_at
  BEFORE UPDATE ON public.buildings
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- 2. Blocks
CREATE TABLE IF NOT EXISTS public.blocks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  building_id uuid NOT NULL REFERENCES public.buildings(id) ON DELETE CASCADE,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS blocks_building_id_idx ON public.blocks(building_id);

DROP TRIGGER IF EXISTS set_blocks_updated_at ON public.blocks;
CREATE TRIGGER set_blocks_updated_at
  BEFORE UPDATE ON public.blocks
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- 3. Floors
CREATE TABLE IF NOT EXISTS public.floors (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  block_id uuid NOT NULL REFERENCES public.blocks(id) ON DELETE CASCADE,
  floor_number integer NOT NULL,
  name text NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT floors_block_floor_unique UNIQUE (block_id, floor_number)
);

CREATE INDEX IF NOT EXISTS floors_block_id_idx ON public.floors(block_id);

DROP TRIGGER IF EXISTS set_floors_updated_at ON public.floors;
CREATE TRIGGER set_floors_updated_at
  BEFORE UPDATE ON public.floors
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- 4. Rooms (Note: frontend stores floors.floor_number in rooms.floor_id as INTEGER)
CREATE TABLE IF NOT EXISTS public.rooms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  block_id uuid NOT NULL REFERENCES public.blocks(id) ON DELETE CASCADE,
  floor_id integer NOT NULL,
  name text NOT NULL,
  building_name text NULL DEFAULT '',
  block_name text NULL DEFAULT '',
  floor_number integer NULL,
  room_number text NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fk_rooms_floor_composite FOREIGN KEY (block_id, floor_id)
    REFERENCES public.floors(block_id, floor_number)
    ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS rooms_block_floor_idx ON public.rooms(block_id, floor_id);

DROP TRIGGER IF EXISTS set_rooms_updated_at ON public.rooms;
CREATE TRIGGER set_rooms_updated_at
  BEFORE UPDATE ON public.rooms
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Auto-populate room location fields before insert/update
CREATE OR REPLACE FUNCTION public.populate_room_location_before()
RETURNS TRIGGER AS $$
BEGIN
  NEW.room_number := NEW.name;
  NEW.floor_number := NEW.floor_id;
  SELECT bl.name, b.name
    INTO NEW.block_name, NEW.building_name
  FROM public.blocks bl
  JOIN public.buildings b ON bl.building_id = b.id
  WHERE bl.id = NEW.block_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS room_populate_location_before ON public.rooms;
CREATE TRIGGER room_populate_location_before
  BEFORE INSERT OR UPDATE OF name, block_id, floor_id ON public.rooms
  FOR EACH ROW EXECUTE FUNCTION public.populate_room_location_before();

-- 5. Students
CREATE TABLE IF NOT EXISTS public.students (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  registration_no text NOT NULL UNIQUE,
  phone_number text NULL DEFAULT '',
  parent_phone_number text NULL,
  room_id uuid NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
  photo_url text NULL,
  building_id uuid NULL,
  building_name text NULL DEFAULT '',
  block_id uuid NULL,
  block_name text NULL DEFAULT '',
  floor_id uuid NULL,
  floor_number integer NULL,
  room_number text NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS students_room_id_idx ON public.students(room_id);
CREATE INDEX IF NOT EXISTS students_registration_no_idx ON public.students(registration_no);

DROP TRIGGER IF EXISTS set_students_updated_at ON public.students;
CREATE TRIGGER set_students_updated_at
  BEFORE UPDATE ON public.students
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Auto-populate student denormalized location columns whenever room_id is set/changed
CREATE OR REPLACE FUNCTION public.populate_student_location_before()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.room_id IS NOT NULL THEN
    SELECT
      b.id,
      b.name,
      bl.id,
      bl.name,
      f.id,
      f.floor_number,
      r.name
    INTO
      NEW.building_id,
      NEW.building_name,
      NEW.block_id,
      NEW.block_name,
      NEW.floor_id,
      NEW.floor_number,
      NEW.room_number
    FROM public.rooms r
    JOIN public.floors f ON r.floor_id = f.floor_number AND r.block_id = f.block_id
    JOIN public.blocks bl ON r.block_id = bl.id
    JOIN public.buildings b ON bl.building_id = b.id
    WHERE r.id = NEW.room_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS student_populate_location_before ON public.students;
CREATE TRIGGER student_populate_location_before
  BEFORE INSERT OR UPDATE OF room_id ON public.students
  FOR EACH ROW EXECUTE FUNCTION public.populate_student_location_before();

-- Cascade rename triggers for room, block, and building renames
CREATE OR REPLACE FUNCTION public.update_student_location_on_room_change()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND (OLD.name IS DISTINCT FROM NEW.name OR OLD.floor_id IS DISTINCT FROM NEW.floor_id OR OLD.block_id IS DISTINCT FROM NEW.block_id) THEN
    UPDATE public.students
    SET room_number = NEW.name,
        floor_number = NEW.floor_id,
        block_name = NEW.block_name,
        building_name = NEW.building_name
    WHERE room_id = NEW.id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS room_update_student_location ON public.rooms;
CREATE TRIGGER room_update_student_location
  AFTER UPDATE ON public.rooms
  FOR EACH ROW EXECUTE FUNCTION public.update_student_location_on_room_change();

CREATE OR REPLACE FUNCTION public.update_student_location_on_block_change()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.name IS DISTINCT FROM NEW.name THEN
    UPDATE public.rooms SET block_name = NEW.name WHERE block_id = NEW.id;
    UPDATE public.students s
    SET block_name = NEW.name
    FROM public.rooms r
    WHERE s.room_id = r.id AND r.block_id = NEW.id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS block_update_student_location ON public.blocks;
CREATE TRIGGER block_update_student_location
  AFTER UPDATE ON public.blocks
  FOR EACH ROW EXECUTE FUNCTION public.update_student_location_on_block_change();

CREATE OR REPLACE FUNCTION public.update_student_location_on_building_change()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.name IS DISTINCT FROM NEW.name THEN
    UPDATE public.rooms r
    SET building_name = NEW.name
    FROM public.blocks bl
    WHERE r.block_id = bl.id AND bl.building_id = NEW.id;

    UPDATE public.students s
    SET building_name = NEW.name
    FROM public.rooms r
    JOIN public.blocks bl ON r.block_id = bl.id
    WHERE s.room_id = r.id AND bl.building_id = NEW.id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS building_update_student_location ON public.buildings;
CREATE TRIGGER building_update_student_location
  AFTER UPDATE ON public.buildings
  FOR EACH ROW EXECUTE FUNCTION public.update_student_location_on_building_change();

-- 6. Attendance
CREATE TABLE IF NOT EXISTS public.attendance (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NULL REFERENCES public.students(id) ON DELETE CASCADE,
  status text NOT NULL CHECK (status = ANY (ARRAY['P'::text, 'A'::text, 'L'::text, 'H'::text])),
  date date NOT NULL,
  room_id uuid NULL REFERENCES public.rooms(id) ON DELETE SET NULL,
  building_name text NULL DEFAULT '',
  block_name text NULL DEFAULT '',
  floor_number integer NULL DEFAULT 1,
  room_number text NULL DEFAULT '',
  notes text NULL DEFAULT '',
  created_at timestamptz NULL DEFAULT now(),
  updated_at timestamptz NULL DEFAULT now(),
  CONSTRAINT attendance_student_date_unique UNIQUE (student_id, date)
);

CREATE INDEX IF NOT EXISTS attendance_date_idx ON public.attendance(date);
CREATE INDEX IF NOT EXISTS attendance_student_id_idx ON public.attendance(student_id);
CREATE INDEX IF NOT EXISTS attendance_room_id_idx ON public.attendance(room_id);
CREATE INDEX IF NOT EXISTS attendance_building_name_idx ON public.attendance(building_name);
CREATE INDEX IF NOT EXISTS attendance_block_name_idx ON public.attendance(block_name);
CREATE INDEX IF NOT EXISTS attendance_floor_number_idx ON public.attendance(floor_number);
CREATE INDEX IF NOT EXISTS attendance_notes_idx ON public.attendance(notes);

DROP TRIGGER IF EXISTS set_attendance_updated_at ON public.attendance;
CREATE TRIGGER set_attendance_updated_at
  BEFORE UPDATE ON public.attendance
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE OR REPLACE FUNCTION public.set_attendance_location_details()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.student_id IS NOT NULL THEN
    SELECT s.building_name, s.block_name, s.floor_number, s.room_number, COALESCE(NEW.room_id, s.room_id)
      INTO NEW.building_name, NEW.block_name, NEW.floor_number, NEW.room_number, NEW.room_id
    FROM public.students s
    WHERE s.id = NEW.student_id;
  ELSIF NEW.room_id IS NOT NULL THEN
    SELECT r.building_name, r.block_name, r.floor_number, r.room_number
      INTO NEW.building_name, NEW.block_name, NEW.floor_number, NEW.room_number
    FROM public.rooms r
    WHERE r.id = NEW.room_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS attendance_location_details_before ON public.attendance;
CREATE TRIGGER attendance_location_details_before
  BEFORE INSERT OR UPDATE OF student_id, room_id ON public.attendance
  FOR EACH ROW EXECUTE FUNCTION public.set_attendance_location_details();

-- 7. Holidays
CREATE TABLE IF NOT EXISTS public.holidays (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  date date NOT NULL UNIQUE,
  name text NULL DEFAULT '',
  description text NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 8. Attendance Settings
CREATE TABLE IF NOT EXISTS public.attendance_settings (
  id uuid PRIMARY KEY DEFAULT '00000000-0000-0000-0000-000000000000'::uuid,
  start_time time without time zone NOT NULL DEFAULT '09:00'::time,
  end_time time without time zone NOT NULL DEFAULT '17:00'::time,
  is_active boolean NOT NULL DEFAULT false,
  password text NULL DEFAULT 'admin123',
  time_interval integer NULL DEFAULT 15 CHECK (time_interval > 0),
  late_threshold integer NULL DEFAULT 15 CHECK (late_threshold >= 0),
  allow_manual_marking boolean NULL DEFAULT false,
  auto_mark_absent boolean NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT single_settings CHECK (id = '00000000-0000-0000-0000-000000000000'::uuid),
  CONSTRAINT valid_times CHECK (start_time < end_time)
);

DROP TRIGGER IF EXISTS set_attendance_settings_updated_at ON public.attendance_settings;
CREATE TRIGGER set_attendance_settings_updated_at
  BEFORE UPDATE ON public.attendance_settings
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

INSERT INTO public.attendance_settings (
  id, start_time, end_time, is_active, password, time_interval, late_threshold, allow_manual_marking, auto_mark_absent
) VALUES (
  '00000000-0000-0000-0000-000000000000',
  '09:00',
  '17:00',
  false,
  'admin123',
  15,
  15,
  false,
  false
) ON CONFLICT (id) DO NOTHING;

-- 9. Recognition Confidence & Analytics Views
CREATE TABLE IF NOT EXISTS public.recognition_confidence (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NULL REFERENCES public.students(id) ON DELETE SET NULL,
  confidence_score numeric NOT NULL,
  recognition_time numeric NOT NULL,
  success boolean NOT NULL,
  date timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  notes text NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS recognition_confidence_student_id_idx ON public.recognition_confidence(student_id);
CREATE INDEX IF NOT EXISTS recognition_confidence_date_idx ON public.recognition_confidence(date);
CREATE INDEX IF NOT EXISTS recognition_confidence_success_idx ON public.recognition_confidence(success);

CREATE OR REPLACE VIEW public.daily_confidence_stats AS
SELECT
  date_trunc('day', date) AS day,
  COUNT(*) AS total_recognitions,
  COUNT(*) FILTER (WHERE success = true) AS successful_recognitions,
  ROUND(AVG(CASE WHEN confidence_score <= 1 THEN confidence_score * 100 ELSE confidence_score END)::numeric, 2) AS avg_confidence,
  ROUND(MIN(CASE WHEN confidence_score <= 1 THEN confidence_score * 100 ELSE confidence_score END)::numeric, 2) AS min_confidence,
  ROUND(MAX(CASE WHEN confidence_score <= 1 THEN confidence_score * 100 ELSE confidence_score END)::numeric, 2) AS max_confidence,
  ROUND(AVG(recognition_time)::numeric, 2) AS avg_recognition_time
FROM public.recognition_confidence
GROUP BY date_trunc('day', date)
ORDER BY day DESC;

CREATE OR REPLACE VIEW public.student_confidence_stats AS
SELECT
  s.id AS student_id,
  s.name AS student_name,
  s.registration_no,
  COUNT(rc.id) AS total_recognitions,
  COUNT(rc.id) FILTER (WHERE rc.success = true) AS successful_recognitions,
  ROUND((COUNT(rc.id) FILTER (WHERE rc.success = true)::numeric / NULLIF(COUNT(rc.id), 0)) * 100, 2) AS success_rate,
  ROUND(AVG(CASE WHEN rc.confidence_score <= 1 THEN rc.confidence_score * 100 ELSE rc.confidence_score END)::numeric, 2) AS avg_confidence,
  ROUND(AVG(rc.recognition_time)::numeric, 2) AS avg_recognition_time
FROM public.students s
LEFT JOIN public.recognition_confidence rc ON s.id = rc.student_id
GROUP BY s.id, s.name, s.registration_no
ORDER BY avg_confidence DESC NULLS LAST;

-- 10. RPC Function: delete_student_with_password
CREATE OR REPLACE FUNCTION public.delete_student_with_password(
  student_id uuid,
  admin_password text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  stored_password text;
BEGIN
  SELECT password INTO stored_password
  FROM public.attendance_settings
  WHERE id = '00000000-0000-0000-0000-000000000000';

  IF stored_password = admin_password THEN
    DELETE FROM public.students WHERE id = student_id;
    RETURN TRUE;
  ELSE
    RETURN FALSE;
  END IF;
END;
$$;

-- 11. Permissions for PostgREST roles (anon, authenticated, service_role)
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO anon, authenticated, service_role;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO anon, authenticated, service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon, authenticated, service_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO anon, authenticated, service_role;
