alter table public.schools
  add column if not exists address text,
  add column if not exists phone text,
  add column if not exists director_name text,
  add column if not exists motto text,
  add column if not exists logo_path text,
  add column if not exists logo_url text;

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'school-logos',
  'school-logos',
  true,
  4194304,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Anyone can read school logos" on storage.objects;
create policy "Anyone can read school logos"
  on storage.objects for select to public
  using (bucket_id = 'school-logos');

drop policy if exists "School members upload their logo" on storage.objects;
create policy "School members upload their logo"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'school-logos'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and (
      public.is_school_admin()
      or exists (
        select 1 from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  );

drop policy if exists "School members update their logo" on storage.objects;
create policy "School members update their logo"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'school-logos'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and (
      public.is_school_admin()
      or exists (
        select 1 from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  )
  with check (
    bucket_id = 'school-logos'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and (
      public.is_school_admin()
      or exists (
        select 1 from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  );

drop policy if exists "School members remove their logo" on storage.objects;
create policy "School members remove their logo"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'school-logos'
    and (storage.foldername(name))[1] = public.current_school_id()::text
    and (
      public.is_school_admin()
      or exists (
        select 1 from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  );
