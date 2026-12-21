-- Add the extra identity and school-history fields used by the student register.
alter table public.students
  add column if not exists birth_place text,
  add column if not exists admission_class text,
  add column if not exists identity_reference text,
  add column if not exists enrolled_on date,
  add column if not exists guardian_relationship text,
  add column if not exists exit_on date,
  add column if not exists exit_destination text;

alter table public.students
  drop constraint if exists students_exit_after_enrollment;
alter table public.students
  add constraint students_exit_after_enrollment
  check (enrolled_on is null or exit_on is null or exit_on >= enrolled_on);
