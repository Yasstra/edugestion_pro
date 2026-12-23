-- Migration 034 : champs officiels Burkina Faso pour les ecoles et table bulletins
alter table public.schools add column if not exists dreppnf text;
alter table public.schools add column if not exists dpeppnf text;
alter table public.schools add column if not exists ceb text;
alter table public.schools add column if not exists devise text default 'La Patrie ou la Mort, nous Vaincrons';

create table if not exists public.bulletins (
  id uuid primary key default gen_random_uuid(),
  eleve_id uuid references public.students(id) on delete cascade,
  classe_id uuid references public.classes(id),
  annee_scolaire text not null,
  trimestre int check (trimestre in (1, 2, 3)),
  total_points numeric(6,2),
  moyenne numeric(4,2),
  rang int,
  effectif int,
  absences_justifiees int default 0,
  absences_non_justifiees int default 0,
  appreciation_maitre text,
  decision_conseil text,
  created_at timestamptz default now()
);
