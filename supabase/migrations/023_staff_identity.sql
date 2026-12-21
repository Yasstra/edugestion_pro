-- A staff member has one profile per unique professional matricule.
alter table public.profiles add column if not exists matricule text;

create unique index if not exists profiles_matricule_normalized_uidx
  on public.profiles (upper(regexp_replace(trim(matricule), '\s+', '', 'g')))
  where nullif(trim(matricule), '') is not null;

alter table public.profiles drop constraint if exists profiles_matricule_length_check;
alter table public.profiles add constraint profiles_matricule_length_check
  check (matricule is null or length(trim(matricule)) between 2 and 32);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_matricule text := nullif(trim(new.raw_user_meta_data ->> 'matricule'), '');
begin
  if v_matricule is null then
    raise exception 'staff_matricule_required';
  end if;
  insert into public.profiles (id, first_name, last_name, matricule, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'first_name', ''),
    coalesce(new.raw_user_meta_data ->> 'last_name', ''),
    v_matricule,
    nullif(trim(new.raw_user_meta_data ->> 'phone'), '')
  );
  return new;
end;
$$;

create or replace function public.keep_staff_matricule_immutable()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.matricule is not null and new.matricule is distinct from old.matricule then
    raise exception 'staff_matricule_is_immutable';
  end if;
  if new.matricule is not null then
    new.matricule := trim(new.matricule);
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_keep_matricule_immutable on public.profiles;
create trigger profiles_keep_matricule_immutable
  before update of matricule on public.profiles
  for each row execute function public.keep_staff_matricule_immutable();

grant update (matricule) on public.profiles to authenticated;
