-- 0003_flexible_attendance_times.sql
-- Allow any distinct start_time and end_time (including overnight windows such as 22:00 -> 01:30).

ALTER TABLE public.attendance_settings
  DROP CONSTRAINT IF EXISTS valid_times;

ALTER TABLE public.attendance_settings
  ADD CONSTRAINT valid_times CHECK (start_time <> end_time);
