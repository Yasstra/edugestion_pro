-- Teachers see students and attendance only for classes they teach.
-- School admins retain school-wide access for supervision.
drop policy if exists "School members can read students"
  on public.students;

create policy "Teachers and admins can read permitted students"
  on public.students for select to authenticated
  using (
    exists (
      select 1
      from public.classes c
      where c.id = students.class_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  );

drop policy if exists "Teachers can read attendance in their school"
  on public.attendance;

create policy "Teachers and admins can read permitted attendance"
  on public.attendance for select to authenticated
  using (
    exists (
      select 1
      from public.students s
      join public.classes c on c.id = s.class_id
      where s.id = attendance.student_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  );

drop policy if exists "School admins can update their school"
  on public.schools;

create policy "Only school admins can update their school"
  on public.schools for update to authenticated
  using (
    id = public.current_school_id()
    and public.is_school_admin()
  )
  with check (
    id = public.current_school_id()
    and public.is_school_admin()
  );

-- The account that creates the first workspace owns school administration.
-- Prevent a second RPC call from silently moving that account to a new school.
create or replace function public.create_initial_workspace(
  p_school_name text,
  p_district text,
  p_year_label text,
  p_starts_on date,
  p_ends_on date,
  p_class_name text,
  p_level text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_school_id uuid;
  v_year_id uuid;
  v_class_id uuid;
begin
  if v_user_id is null then
    raise exception 'authentication_required';
  end if;

  if exists (
    select 1 from public.profiles
    where id = v_user_id and school_id is not null
  ) then
    raise exception 'workspace_already_configured';
  end if;

  if nullif(trim(p_school_name), '') is null
     or nullif(trim(p_year_label), '') is null
     or nullif(trim(p_class_name), '') is null
     or nullif(trim(p_level), '') is null
     or p_ends_on <= p_starts_on then
    raise exception 'required_fields_invalid';
  end if;

  insert into public.schools (name, district)
  values (trim(p_school_name), nullif(trim(p_district), ''))
  returning id into v_school_id;

  update public.profiles
  set school_id = v_school_id, role = 'admin', updated_at = now()
  where id = v_user_id;

  if not found then
    insert into public.profiles (id, first_name, last_name, role, school_id)
    values (v_user_id, '', '', 'admin', v_school_id);
  end if;

  insert into public.school_years (
    school_id, label, starts_on, ends_on, is_active
  )
  values (
    v_school_id, trim(p_year_label), p_starts_on, p_ends_on, true
  )
  returning id into v_year_id;

  insert into public.classes (
    school_id, school_year_id, name, level, teacher_id
  )
  values (
    v_school_id, v_year_id, trim(p_class_name), trim(p_level), v_user_id
  )
  returning id into v_class_id;

  return jsonb_build_object(
    'school_id', v_school_id,
    'school_year_id', v_year_id,
    'class_id', v_class_id
  );
end;
$$;
