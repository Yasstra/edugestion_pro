alter table public.attendance
  add column if not exists attendance_session text not null default 'day';

alter table public.attendance
  drop constraint if exists attendance_attendance_session_check;

alter table public.attendance
  add constraint attendance_attendance_session_check
  check (attendance_session in ('day', 'morning', 'evening'));

alter table public.attendance
  drop constraint if exists attendance_student_id_attendance_date_key;

create unique index if not exists attendance_student_date_session_key
  on public.attendance (student_id, attendance_date, attendance_session);
