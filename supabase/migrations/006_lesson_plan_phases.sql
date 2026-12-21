alter table public.lesson_plans
  add column if not exists phase_introduction text,
  add column if not exists phase_development text,
  add column if not exists phase_closure text;
