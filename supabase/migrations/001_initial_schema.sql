create extension if not exists "pgcrypto";

create type public.user_role as enum ('teacher', 'admin');
create type public.student_gender as enum ('girl', 'boy');
create type public.attendance_status as enum ('present', 'absent', 'late', 'excused');

create table public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  district text,
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  first_name text not null,
  last_name text not null,
  phone text,
  role public.user_role not null default 'teacher',
  school_id uuid references public.schools(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.school_years (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  label text not null,
  starts_on date not null,
  ends_on date not null,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  constraint school_year_dates_valid check (ends_on > starts_on)
);

create table public.classes (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  school_year_id uuid not null references public.school_years(id) on delete cascade,
  name text not null,
  level text not null,
  teacher_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.students (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  registration text,
  first_name text not null,
  last_name text not null,
  gender public.student_gender not null,
  birth_date date,
  guardian_name text,
  guardian_phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index students_registration_per_class_idx
  on public.students (class_id, registration)
  where registration is not null;

create table public.attendance (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  attendance_date date not null,
  status public.attendance_status not null,
  observation text,
  recorded_by uuid not null references public.profiles(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (student_id, attendance_date)
);

create or replace function public.current_school_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select school_id from public.profiles where id = auth.uid();
$$;

create or replace function public.is_school_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

alter table public.schools enable row level security;
alter table public.profiles enable row level security;
alter table public.school_years enable row level security;
alter table public.classes enable row level security;
alter table public.students enable row level security;
alter table public.attendance enable row level security;

create policy "Users can read their school"
  on public.schools for select to authenticated
  using (id = public.current_school_id());

create policy "Authenticated users can create a school"
  on public.schools for insert to authenticated
  with check (true);

create policy "Users can read profiles in their school"
  on public.profiles for select to authenticated
  using (school_id = public.current_school_id());

create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

create policy "Users can create their school year"
  on public.school_years for insert to authenticated
  with check (school_id = public.current_school_id() or public.current_school_id() is null);

create policy "Users can create their first class"
  on public.classes for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and (school_id = public.current_school_id() or public.current_school_id() is null)
  );

create policy "School members can read school years"
  on public.school_years for select to authenticated
  using (school_id = public.current_school_id());

create policy "Admins can manage school years"
  on public.school_years for all to authenticated
  using (school_id = public.current_school_id() and public.is_school_admin())
  with check (school_id = public.current_school_id() and public.is_school_admin());

create policy "School members can read classes"
  on public.classes for select to authenticated
  using (school_id = public.current_school_id());

create policy "Teachers can manage their classes"
  on public.classes for all to authenticated
  using (
    school_id = public.current_school_id()
    and (teacher_id = auth.uid() or public.is_school_admin())
  )
  with check (
    school_id = public.current_school_id()
    and (teacher_id = auth.uid() or public.is_school_admin())
  );

create policy "School members can read students"
  on public.students for select to authenticated
  using (
    exists (
      select 1 from public.classes c
      where c.id = students.class_id
        and c.school_id = public.current_school_id()
    )
  );

create policy "Teachers can manage students in their classes"
  on public.students for all to authenticated
  using (
    exists (
      select 1 from public.classes c
      where c.id = students.class_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  )
  with check (
    exists (
      select 1 from public.classes c
      where c.id = students.class_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  );

create policy "Teachers can read attendance in their school"
  on public.attendance for select to authenticated
  using (
    exists (
      select 1
      from public.students s
      join public.classes c on c.id = s.class_id
      where s.id = attendance.student_id
        and c.school_id = public.current_school_id()
    )
  );

create policy "Teachers can manage attendance in their classes"
  on public.attendance for all to authenticated
  using (
    exists (
      select 1
      from public.students s
      join public.classes c on c.id = s.class_id
      where s.id = attendance.student_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  )
  with check (
    recorded_by = auth.uid()
    and exists (
      select 1
      from public.students s
      join public.classes c on c.id = s.class_id
      where s.id = attendance.student_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  );

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, first_name, last_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'first_name', ''),
    coalesce(new.raw_user_meta_data ->> 'last_name', '')
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();
