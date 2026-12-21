-- Structured school and class registers with revision history and role scoped access.
create table if not exists public.school_register_entries (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null default public.current_school_id()
    references public.schools(id) on delete cascade,
  school_year_id uuid references public.school_years(id) on delete set null,
  class_id uuid references public.classes(id) on delete set null,
  student_id uuid references public.students(id) on delete set null,
  record_type text not null check (record_type in (
    'synoptic_assessment', 'enrollment_summary', 'monthly_checklist', 'student_followup', 'remediation', 'family_communication',
    'class_inventory', 'weekly_duty', 'school_inventory', 'supplies_stock',
    'incoming_mail', 'outgoing_mail', 'staff_transmission', 'teacher_meeting',
    'director_log', 'staff_attendance', 'activity_report', 'staff_evaluation'
  )),
  title text not null,
  record_date date not null default current_date,
  period text,
  data jsonb not null default '{}'::jsonb,
  status text not null default 'draft' check (status in ('draft', 'finalized')),
  revision integer not null default 1 check (revision > 0),
  created_by uuid not null default auth.uid() references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  finalized_at timestamptz,
  check (length(trim(title)) > 0)
);

create index if not exists school_register_entries_school_date_idx
  on public.school_register_entries (school_id, record_date desc);
create index if not exists school_register_entries_class_type_idx
  on public.school_register_entries (class_id, record_type, record_date desc);
create index if not exists school_register_entries_student_idx
  on public.school_register_entries (student_id, record_date desc)
  where student_id is not null;

create or replace function public.is_school_register_admin_only(p_record_type text)
returns boolean
language sql
immutable
set search_path = public
as $$
  select p_record_type in (
    'enrollment_summary', 'school_inventory', 'supplies_stock',
    'incoming_mail', 'outgoing_mail', 'staff_transmission', 'teacher_meeting',
    'director_log', 'staff_attendance', 'activity_report', 'staff_evaluation'
  );
$$;

create or replace function public.validate_school_register_entry_scope()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_class_school_id uuid;
  v_class_year_id uuid;
  v_student_class_id uuid;
begin
  if new.status = 'finalized' and new.finalized_at is null then
    new.finalized_at := now();
  end if;
  if new.class_id is not null then
    select c.school_id, c.school_year_id
    into v_class_school_id, v_class_year_id
    from public.classes c
    where c.id = new.class_id;

    if not found or v_class_school_id is distinct from new.school_id then
      raise exception 'register_class_out_of_school';
    end if;
    if new.school_year_id is null then
      new.school_year_id := v_class_year_id;
    elsif new.school_year_id is distinct from v_class_year_id then
      raise exception 'register_year_does_not_match_class';
    end if;
  end if;

  if new.school_year_id is not null and not exists (
    select 1 from public.school_years y
    where y.id = new.school_year_id and y.school_id = new.school_id
  ) then
    raise exception 'register_year_out_of_school';
  end if;

  if new.student_id is not null then
    select s.class_id into v_student_class_id
    from public.students s where s.id = new.student_id;
    if not found or new.class_id is null
       or v_student_class_id is distinct from new.class_id then
      raise exception 'register_student_out_of_class';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists school_register_entries_validate_scope
  on public.school_register_entries;
create trigger school_register_entries_validate_scope
  before insert or update on public.school_register_entries
  for each row execute function public.validate_school_register_entry_scope();

create table if not exists public.school_register_entry_revisions (
  id bigint generated always as identity primary key,
  entry_id uuid not null references public.school_register_entries(id) on delete cascade,
  revision integer not null,
  snapshot jsonb not null,
  changed_by uuid references public.profiles(id) on delete set null,
  changed_at timestamptz not null default now(),
  unique (entry_id, revision)
);

alter table public.school_register_entries enable row level security;
alter table public.school_register_entry_revisions enable row level security;

drop policy if exists "School members read permitted registers"
  on public.school_register_entries;
create policy "School members read permitted registers"
  on public.school_register_entries for select to authenticated
  using (
    school_id = public.current_school_id()
    and (not public.is_school_register_admin_only(record_type) or public.is_school_admin())
    and (
      public.is_school_admin()
      or (
        class_id is not null
        and exists (
          select 1 from public.classes c
          where c.id = school_register_entries.class_id
            and c.school_id = public.current_school_id()
            and c.teacher_id = auth.uid()
        )
      )
    )
  );

drop policy if exists "School members create permitted registers"
  on public.school_register_entries;
create policy "School members create permitted registers"
  on public.school_register_entries for insert to authenticated
  with check (
    school_id = public.current_school_id()
    and created_by = auth.uid()
    and (not public.is_school_register_admin_only(record_type) or public.is_school_admin())
    and (
      (public.is_school_admin() and (class_id is null or exists (
        select 1 from public.classes c
        where c.id = school_register_entries.class_id
          and c.school_id = public.current_school_id()
      )))
      or (
        not public.is_school_admin()
        and class_id is not null
        and exists (
          select 1 from public.classes c
          where c.id = school_register_entries.class_id
            and c.school_id = public.current_school_id()
            and c.teacher_id = auth.uid()
        )
      )
    )
  );

drop policy if exists "School members update register drafts"
  on public.school_register_entries;
create policy "School members update register drafts"
  on public.school_register_entries for update to authenticated
  using (
    (status = 'draft' or (status = 'finalized' and created_by = auth.uid()))
    and school_id = public.current_school_id()
    and (not public.is_school_register_admin_only(record_type) or public.is_school_admin())
    and (
      public.is_school_admin()
      or (class_id is not null and exists (
        select 1 from public.classes c
        where c.id = school_register_entries.class_id
          and c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      ))
    )
  )
  with check (
    school_id = public.current_school_id()
    and (not public.is_school_register_admin_only(record_type) or public.is_school_admin())
    and (
      (public.is_school_admin() and (class_id is null or exists (
        select 1 from public.classes c
        where c.id = school_register_entries.class_id
          and c.school_id = public.current_school_id()
      )))
      or (not public.is_school_admin() and class_id is not null and exists (
        select 1 from public.classes c
        where c.id = school_register_entries.class_id
          and c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      ))
    )
  );

drop policy if exists "School members delete register drafts"
  on public.school_register_entries;
create policy "School members delete register drafts"
  on public.school_register_entries for delete to authenticated
  using (
    status = 'draft'
    and school_id = public.current_school_id()
    and (not public.is_school_register_admin_only(record_type) or public.is_school_admin())
    and (
      public.is_school_admin()
      or (class_id is not null and exists (
        select 1 from public.classes c
        where c.id = school_register_entries.class_id
          and c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      ))
    )
  );

drop policy if exists "School members read register revisions"
  on public.school_register_entry_revisions;
create policy "School members read register revisions"
  on public.school_register_entry_revisions for select to authenticated
  using (exists (
    select 1 from public.school_register_entries e
    where e.id = school_register_entry_revisions.entry_id
  ));

create or replace function public.capture_school_register_revision()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.created_by := old.created_by;
  new.created_at := old.created_at;
  new.finalized_at := old.finalized_at;
  new.revision := old.revision;
  if old.status = 'finalized' and (
       old.title is distinct from new.title
       or old.record_date is distinct from new.record_date
       or old.period is distinct from new.period
       or old.data is distinct from new.data
       or old.status is distinct from new.status
       or old.record_type is distinct from new.record_type
       or old.class_id is distinct from new.class_id
       or old.student_id is distinct from new.student_id
       or old.school_year_id is distinct from new.school_year_id
     ) then
    raise exception 'finalized_register_is_immutable';
  end if;
  if old.title is distinct from new.title
     or old.record_date is distinct from new.record_date
     or old.period is distinct from new.period
     or old.data is distinct from new.data
     or old.status is distinct from new.status
     or old.record_type is distinct from new.record_type
     or old.class_id is distinct from new.class_id
     or old.student_id is distinct from new.student_id
     or old.school_year_id is distinct from new.school_year_id then
    insert into public.school_register_entry_revisions (
      entry_id, revision, snapshot, changed_by
    ) values (
      old.id, old.revision,
      to_jsonb(old), auth.uid()
    );
    new.revision := old.revision + 1;
  end if;
  new.updated_at := now();
  if new.status = 'finalized' and old.status <> 'finalized' then
    new.finalized_at := now();
  end if;
  return new;
end;
$$;

drop trigger if exists school_register_entries_capture_revision
  on public.school_register_entries;
create trigger school_register_entries_capture_revision
  before update on public.school_register_entries
  for each row execute function public.capture_school_register_revision();
