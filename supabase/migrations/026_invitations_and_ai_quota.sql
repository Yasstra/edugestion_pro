-- Invitations d'enseignants par code + quota quotidien pour la recherche IA.

create table if not exists public.school_invitations (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  code text not null unique,
  created_by uuid not null references public.profiles(id) on delete cascade,
  expires_at timestamptz not null default (now() + interval '7 days'),
  max_uses integer not null default 10 check (max_uses between 1 and 100),
  uses integer not null default 0 check (uses >= 0),
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.school_invitations enable row level security;

create policy "School admins can read their invitations"
  on public.school_invitations for select to authenticated
  using (school_id = public.current_school_id() and public.is_school_admin());

revoke all on table public.school_invitations from authenticated, anon;
grant select on table public.school_invitations to authenticated;

create or replace function public.create_school_invitation(
  p_max_uses integer default 10,
  p_valid_days integer default 7
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text;
  v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_school uuid := public.current_school_id();
  i integer;
begin
  if auth.uid() is null or v_school is null or not public.is_school_admin() then
    raise exception 'admin_required';
  end if;
  loop
    v_code := '';
    for i in 1..8 loop
      v_code := v_code || substr(
        v_alphabet, 1 + floor(random() * length(v_alphabet))::int, 1
      );
    end loop;
    exit when not exists (
      select 1 from public.school_invitations where code = v_code
    );
  end loop;
  insert into public.school_invitations (
    school_id, code, created_by, expires_at, max_uses
  )
  values (
    v_school, v_code, auth.uid(),
    now() + make_interval(days => greatest(1, least(p_valid_days, 30))),
    greatest(1, least(p_max_uses, 100))
  );
  return v_code;
end;
$$;

create or replace function public.revoke_school_invitation(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_school_admin() then
    raise exception 'admin_required';
  end if;
  update public.school_invitations
  set revoked_at = now()
  where code = upper(trim(p_code))
    and school_id = public.current_school_id();
end;
$$;

create or replace function public.join_school_with_code(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_invite public.school_invitations%rowtype;
begin
  if v_user is null then
    raise exception 'authentication_required';
  end if;
  if exists (
    select 1 from public.profiles where id = v_user and school_id is not null
  ) then
    raise exception 'workspace_already_configured';
  end if;

  select * into v_invite
  from public.school_invitations
  where code = upper(trim(p_code))
  for update;

  if not found
     or v_invite.revoked_at is not null
     or v_invite.expires_at < now()
     or v_invite.uses >= v_invite.max_uses then
    raise exception 'invitation_invalid';
  end if;

  update public.profiles
  set school_id = v_invite.school_id, role = 'teacher', updated_at = now()
  where id = v_user;
  if not found then
    insert into public.profiles (id, first_name, last_name, role, school_id)
    values (v_user, '', '', 'teacher', v_invite.school_id);
  end if;

  update public.school_invitations
  set uses = uses + 1
  where id = v_invite.id;

  return v_invite.school_id;
end;
$$;

revoke all on function public.create_school_invitation(integer, integer) from public;
revoke all on function public.revoke_school_invitation(text) from public;
revoke all on function public.join_school_with_code(text) from public;
grant execute on function public.create_school_invitation(integer, integer) to authenticated;
grant execute on function public.revoke_school_invitation(text) to authenticated;
grant execute on function public.join_school_with_code(text) to authenticated;

-- Quota quotidien de la recherche IA (maitrise des couts).
create table if not exists public.ai_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null default current_date,
  requests integer not null default 0,
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;
revoke all on table public.ai_usage from authenticated, anon;

create or replace function public.consume_ai_quota(p_daily_limit integer default 30)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user uuid := auth.uid();
  v_count integer;
begin
  if v_user is null
     or not exists (
       select 1 from public.profiles where id = v_user and school_id is not null
     ) then
    return false;
  end if;
  insert into public.ai_usage (user_id, day, requests)
  values (v_user, current_date, 1)
  on conflict (user_id, day)
  do update set requests = public.ai_usage.requests + 1
  returning requests into v_count;
  return v_count <= p_daily_limit;
end;
$$;

revoke all on function public.consume_ai_quota(integer) from public;
grant execute on function public.consume_ai_quota(integer) to authenticated;
