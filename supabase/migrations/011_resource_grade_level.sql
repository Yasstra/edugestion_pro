alter table public.resources
  add column if not exists grade_level text;

alter table public.resources
  add constraint resources_grade_level_valid
  check (
    grade_level is null
    or grade_level in ('CP1', 'CP2', 'CE1', 'CE2', 'CM1', 'CM2', 'Inclusives')
  );
