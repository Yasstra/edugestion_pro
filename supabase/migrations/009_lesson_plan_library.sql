alter table public.lesson_plans
  add column if not exists title text,
  add column if not exists disciplinary_field text,
  add column if not exists learning_objectives jsonb not null default '[]'::jsonb,
  add column if not exists lesson_phases jsonb not null default '[]'::jsonb;

update public.lesson_plans
set title = coalesce(title, theme)
where title is null;

alter table public.resources
  add column if not exists disciplinary_field text,
  add column if not exists discipline text;

create table if not exists public.lesson_plan_resources (
  lesson_plan_id uuid not null references public.lesson_plans(id) on delete cascade,
  resource_id uuid not null references public.resources(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  relation_type text not null default 'support',
  created_at timestamptz not null default now(),
  primary key (lesson_plan_id, resource_id)
);

alter table public.lesson_plan_resources enable row level security;

create policy "Teachers manage resources linked to their lesson plans"
  on public.lesson_plan_resources for all to authenticated
  using (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.lesson_plans lp
      where lp.id = lesson_plan_id and lp.teacher_id = auth.uid()
    )
  )
  with check (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.lesson_plans lp
      where lp.id = lesson_plan_id and lp.teacher_id = auth.uid()
    )
    and exists (
      select 1 from public.resources r
      where r.id = resource_id and r.teacher_id = auth.uid()
    )
  );

create index if not exists lesson_plan_resources_resource_idx
  on public.lesson_plan_resources (resource_id);

create index if not exists resources_curriculum_filter_idx
  on public.resources (class_id, disciplinary_field, discipline);
