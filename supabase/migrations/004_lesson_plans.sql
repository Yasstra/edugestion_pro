create table public.lesson_plans (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete restrict,
  lesson_date date not null default current_date,
  subject text not null,
  discipline text,
  theme text not null,
  objective text,
  duration_minutes integer,
  techniques text,
  materials text,
  procedure text,
  assessment text,
  observations text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.lesson_plans enable row level security;

create policy "Teachers can read their lesson plans"
  on public.lesson_plans for select to authenticated
  using (teacher_id = auth.uid());

create policy "Teachers can create their lesson plans"
  on public.lesson_plans for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.teacher_id = auth.uid()
    )
  );

create policy "Teachers can update their lesson plans"
  on public.lesson_plans for update to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

create policy "Teachers can delete their lesson plans"
  on public.lesson_plans for delete to authenticated
  using (teacher_id = auth.uid());
