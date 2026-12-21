-- Migration 025: Educational Territorial Organization (Burkina Faso 2025)
-- DREPPNF (17 Régions), DPEPPNF (47 Provinces), Commune et CEB

alter table public.schools
  add column if not exists region text,
  add column if not exists province text,
  add column if not exists commune text,
  add column if not exists ceb text;

-- Backfill: if ceb is null but district was set, copy district to ceb
update public.schools
set ceb = district
where ceb is null and district is not null;

-- Update create_initial_workspace function with the new territorial fields
drop function if exists public.create_initial_workspace(text, text, text, date, date, text, text);

create or replace function public.create_initial_workspace(
  p_school_name text,
  p_district text,
  p_year_label text,
  p_starts_on date,
  p_ends_on date,
  p_class_name text,
  p_level text,
  p_region text default null,
  p_province text default null,
  p_commune text default null,
  p_ceb text default null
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
  v_ceb text := coalesce(nullif(trim(p_ceb), ''), nullif(trim(p_district), ''));
  v_district text := coalesce(nullif(trim(p_district), ''), v_ceb);
begin
  if v_user_id is null then
    raise exception 'authentication_required';
  end if;

  if nullif(trim(p_school_name), '') is null
     or nullif(trim(p_year_label), '') is null
     or nullif(trim(p_class_name), '') is null
     or nullif(trim(p_level), '') is null then
    raise exception 'required_fields_missing';
  end if;

  insert into public.schools (
    name, district, region, province, commune, ceb
  )
  values (
    trim(p_school_name),
    v_district,
    nullif(trim(p_region), ''),
    nullif(trim(p_province), ''),
    nullif(trim(p_commune), ''),
    v_ceb
  )
  returning id into v_school_id;

  update public.profiles
  set school_id = v_school_id, updated_at = now()
  where id = v_user_id;

  if not found then
    insert into public.profiles (id, first_name, last_name, school_id)
    values (v_user_id, '', '', v_school_id);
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

revoke all on function public.create_initial_workspace(
  text, text, text, date, date, text, text, text, text, text, text
) from public;

grant execute on function public.create_initial_workspace(
  text, text, text, date, date, text, text, text, text, text, text
) to authenticated;
