-- Migration 032 : ajouter un champ de justification aux absences/retards/excuses
alter table public.attendance
  add column if not exists justification text;

create index if not exists attendance_justification_idx
  on public.attendance (justification)
  where justification is not null;
