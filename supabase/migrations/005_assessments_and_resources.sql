create table public.assessments (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete restrict,
  subject text not null,
  title text not null,
  assessment_date date not null default current_date,
  max_score numeric(6,2) not null default 20,
  period text,
  created_at timestamptz not null default now()
);

create table public.grades (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.assessments(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  score numeric(6,2) not null,
  comment text,
  created_at timestamptz not null default now(),
  unique (assessment_id, student_id)
);

create table public.resources (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  class_id uuid references public.classes(id) on delete cascade,
  title text not null,
  resource_type text not null,
  file_url text,
  subject text,
  tags text,
  created_at timestamptz not null default now()
);

alter table public.assessments enable row level security;
alter table public.grades enable row level security;
alter table public.resources enable row level security;

create policy "Teachers manage their assessments"
  on public.assessments for all to authenticated
  using (teacher_id = auth.uid())
  with check (
    teacher_id = auth.uid()
    and exists (select 1 from public.classes c where c.id = class_id and c.teacher_id = auth.uid())
  );

create policy "Teachers manage grades in their assessments"
  on public.grades for all to authenticated
  using (exists (
    select 1 from public.assessments a
    where a.id = assessment_id and a.teacher_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.assessments a
    where a.id = assessment_id and a.teacher_id = auth.uid()
  ));

create policy "Teachers manage their resources"
  on public.resources for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());
