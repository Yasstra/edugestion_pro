-- Devoirs, évaluations trimestrielles et examens blancs classés par classe.
create table if not exists public.class_materials (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null default public.current_school_id()
    references public.schools(id) on delete cascade,
  school_year_id uuid not null references public.school_years(id) on delete cascade,
  class_id uuid not null references public.classes(id) on delete cascade,
  teacher_id uuid not null default auth.uid() references public.profiles(id),
  material_type text not null check (material_type in ('homework', 'quarterly_assessment', 'mock_exam_cm2')),
  subject text not null,
  title text not null,
  period text,
  material_date date not null default current_date,
  content text,
  file_path text,
  file_name text,
  file_mime_type text,
  file_size bigint,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (length(trim(subject)) > 0 and length(trim(title)) > 0),
  check (nullif(trim(coalesce(content, '')), '') is not null or file_path is not null),
  check ((file_path is null and file_name is null and file_mime_type is null and file_size is null)
      or (file_path is not null and file_name is not null and file_mime_type in (
        'application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
      )))
);

create index if not exists class_materials_filter_idx
  on public.class_materials (school_id, school_year_id, class_id, material_type, subject, material_date desc);

create or replace function public.validate_class_material_scope()
returns trigger language plpgsql security invoker set search_path = public as $$
declare
  v_school_id uuid;
  v_year_id uuid;
  v_level text;
begin
  select c.school_id, c.school_year_id, c.level
    into v_school_id, v_year_id, v_level
    from public.classes c where c.id = new.class_id;
  if not found or v_school_id is distinct from new.school_id
     or v_year_id is distinct from new.school_year_id then
    raise exception 'material_class_scope_mismatch';
  end if;
  if new.material_type = 'mock_exam_cm2' and upper(v_level) not like '%CM2%' then
    raise exception 'mock_exam_requires_cm2_class';
  end if;
  if new.file_path is not null and (
    split_part(new.file_path, '/', 1) <> new.school_id::text
    or split_part(new.file_path, '/', 2) <> new.class_id::text
    or split_part(new.file_path, '/', 3) <> new.id::text
  ) then
    raise exception 'material_file_path_scope_mismatch';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists class_materials_validate_scope on public.class_materials;
create trigger class_materials_validate_scope before insert or update on public.class_materials
  for each row execute function public.validate_class_material_scope();

alter table public.class_materials enable row level security;
drop policy if exists "School members read class materials" on public.class_materials;
create policy "School members read class materials" on public.class_materials
  for select to authenticated using (school_id = public.current_school_id());
drop policy if exists "Teachers and admins manage class materials" on public.class_materials;
create policy "Teachers and admins manage class materials" on public.class_materials
  for all to authenticated
  using (school_id = public.current_school_id() and (teacher_id = auth.uid() or public.is_school_admin()))
  with check (
    school_id = public.current_school_id()
    and teacher_id = auth.uid()
    and exists (
      select 1 from public.classes c where c.id = class_materials.class_id
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin())
    )
  );

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('class-materials', 'class-materials', false, 20971520,
  array['application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
on conflict (id) do update set public = false, file_size_limit = 20971520,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "School members read class material files" on storage.objects;
create policy "School members read class material files" on storage.objects
  for select to authenticated using (
    bucket_id = 'class-materials'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and exists (select 1 from public.classes c
      where c.id::text = (storage.foldername(name))[2]
        and c.school_id = public.current_school_id())
  );
drop policy if exists "Teachers upload class material files" on storage.objects;
create policy "Teachers upload class material files" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'class-materials'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and exists (select 1 from public.classes c
      where c.id::text = (storage.foldername(name))[2]
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin()))
  );
drop policy if exists "Teachers delete class material files" on storage.objects;
create policy "Teachers delete class material files" on storage.objects
  for delete to authenticated using (
    bucket_id = 'class-materials'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and exists (select 1 from public.classes c
      where c.id::text = (storage.foldername(name))[2]
        and c.school_id = public.current_school_id()
        and (c.teacher_id = auth.uid() or public.is_school_admin()))
  );
