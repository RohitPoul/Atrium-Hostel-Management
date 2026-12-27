-- Add optional leave start and end times to attendance records so hostel
-- leave entries can track exact departure and return timestamps.
ALTER TABLE public.attendance
  ADD COLUMN IF NOT EXISTS leave_start_time time without time zone NULL,
  ADD COLUMN IF NOT EXISTS leave_end_time time without time zone NULL;

NOTIFY pgrst, 'reload schema';
