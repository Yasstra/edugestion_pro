-- The class programme follows the October through May school cycle.
alter table public.program_lessons
  drop constraint if exists program_lessons_academic_month_check;
alter table public.program_lessons
  add constraint program_lessons_academic_month_check
  check (planned_month in (10, 11, 12, 1, 2, 3, 4, 5)) not valid;

-- New and edited timetable slots are Monday to Friday and inside the two school sessions.
alter table public.class_timetable_slots
  drop constraint if exists class_timetable_weekday_check;
alter table public.class_timetable_slots
  add constraint class_timetable_weekday_check
  check (day_of_week between 1 and 5) not valid;

alter table public.class_timetable_slots
  drop constraint if exists class_timetable_school_period_check;
alter table public.class_timetable_slots
  add constraint class_timetable_school_period_check
  check (
    (starts_at >= time '07:30' and ends_at <= time '12:00')
    or (starts_at >= time '15:00' and ends_at <= time '17:00')
  ) not valid;
