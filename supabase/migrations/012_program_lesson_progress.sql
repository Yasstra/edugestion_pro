alter table public.program_lessons
  add column progress_status text not null default 'planned'
    check (progress_status in ('planned', 'in_progress', 'completed', 'postponed')),
  add column progress_completed_on date;
