-- Dossier des activites de l'ecole + photos d'eleves (cartes scolaires).

alter table public.students
  add column if not exists photo_path text;

create table if not exists public.school_activities (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references public.schools(id) on delete cascade,
  school_year_id uuid references public.school_years(id) on delete set null,
  title text not null check (length(trim(title)) between 2 and 160),
  category text not null default 'autre'
    check (category in (
      'pedagogique', 'sportive', 'culturelle', 'sanitaire',
      'reunion', 'cogestion', 'visite', 'autre'
    )),
  activity_date date not null,
  location text,
  participants text,
  description text,
  budget_fcfa numeric(12, 0) check (budget_fcfa is null or budget_fcfa >= 0),
  status text not null default 'prevue'
    check (status in ('prevue', 'realisee', 'annulee')),
  attachment_paths text[] not null default '{}',
  created_by uuid not null default auth.uid() references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists school_activities_school_date_idx
  on public.school_activities (school_id, activity_date desc);

alter table public.school_activities enable row level security;

create policy "School members can read activities"
  on public.school_activities for select to authenticated
  using (school_id = public.current_school_id());

create policy "Members can add activities"
  on public.school_activities for insert to authenticated
  with check (
    school_id = public.current_school_id() and created_by = auth.uid()
  );

create policy "Authors and admins can update activities"
  on public.school_activities for update to authenticated
  using (
    school_id = public.current_school_id()
    and (created_by = auth.uid() or public.is_school_admin())
  )
  with check (school_id = public.current_school_id());

create policy "Admins can delete activities"
  on public.school_activities for delete to authenticated
  using (school_id = public.current_school_id() and public.is_school_admin());

-- Buckets prives : dossier <school_id>/...
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('school-activities', 'school-activities', false, 8388608,
   array['image/jpeg', 'image/png', 'application/pdf']),
  ('student-photos', 'student-photos', false, 2097152,
   array['image/jpeg', 'image/png'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "School members read private files"
  on storage.objects for select to authenticated
  using (
    bucket_id in ('school-activities', 'student-photos')
    and (storage.foldername(name))[1] = public.current_school_id()::text
  );

create policy "School members write private files"
  on storage.objects for insert to authenticated
  with check (
    bucket_id in ('school-activities', 'student-photos')
    and (storage.foldername(name))[1] = public.current_school_id()::text
  );

create policy "Admins delete private files"
  on storage.objects for delete to authenticated
  using (
    bucket_id in ('school-activities', 'student-photos')
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and public.is_school_admin()
  );
