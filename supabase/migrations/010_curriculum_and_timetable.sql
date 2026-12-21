create table public.program_lessons (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  school_year_id uuid not null references public.school_years(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  disciplinary_field text not null,
  discipline text not null,
  subject text not null,
  theme text not null,
  title text not null,
  planned_month smallint not null check (planned_month between 1 and 12),
  sequence integer not null default 1,
  source_document text,
  source_page integer check (source_page is null or source_page > 0),
  source_text text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint program_lessons_sequence_valid check (sequence > 0)
);

create table public.class_timetable_slots (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  school_year_id uuid not null references public.school_years(id) on delete cascade,
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  day_of_week smallint not null check (day_of_week between 1 and 6),
  starts_at time not null,
  ends_at time not null,
  disciplinary_field text not null,
  discipline text not null,
  subject text not null,
  source_document text,
  source_page integer check (source_page is null or source_page > 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint class_timetable_slot_time_valid check (ends_at > starts_at)
);

create index program_lessons_class_month_idx
  on public.program_lessons (class_id, school_year_id, planned_month, sequence);

create index class_timetable_slots_class_day_time_idx
  on public.class_timetable_slots (class_id, school_year_id, day_of_week, starts_at)
  where is_active;

alter table public.program_lessons enable row level security;
alter table public.class_timetable_slots enable row level security;

create policy "Teachers manage program lessons in their classes"
  on public.program_lessons for all to authenticated
  using (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.teacher_id = auth.uid()
    )
  )
  with check (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.teacher_id = auth.uid()
    )
    and exists (
      select 1 from public.school_years sy
      where sy.id = school_year_id
        and sy.school_id = (select c.school_id from public.classes c where c.id = class_id)
    )
  );

create policy "Teachers manage timetable slots in their classes"
  on public.class_timetable_slots for all to authenticated
  using (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.teacher_id = auth.uid()
    )
  )
  with check (
    teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c
      where c.id = class_id and c.teacher_id = auth.uid()
    )
    and exists (
      select 1 from public.school_years sy
      where sy.id = school_year_id
        and sy.school_id = (select c.school_id from public.classes c where c.id = class_id)
    )
  );

alter table public.lesson_plans
  add column program_lesson_id uuid
    references public.program_lessons(id) on delete set null,
  add column timetable_slot_id uuid
    references public.class_timetable_slots(id) on delete set null;

alter table public.resources
  add column theme text,
  add column lesson_title text,
  add column program_lesson_id uuid
    references public.program_lessons(id) on delete set null;

create index resources_program_lesson_idx
  on public.resources (program_lesson_id)
  where program_lesson_id is not null;
