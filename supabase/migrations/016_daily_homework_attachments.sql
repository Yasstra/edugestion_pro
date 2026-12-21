alter table public.lesson_plans
  add column if not exists homework_attachment_path text,
  add column if not exists homework_attachment_name text,
  add column if not exists homework_attachment_mime_type text;

insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'daily-homework',
  'daily-homework',
  false,
  15728640,
  array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Teachers read their homework attachments"
  on storage.objects;
create policy "Teachers read their homework attachments"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'daily-homework'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Teachers upload their homework attachments"
  on storage.objects;
create policy "Teachers upload their homework attachments"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'daily-homework'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Teachers remove their homework attachments"
  on storage.objects;
create policy "Teachers remove their homework attachments"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'daily-homework'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
