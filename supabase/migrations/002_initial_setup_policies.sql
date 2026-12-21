drop policy if exists "Authenticated users can create a school"
  on public.schools;
create policy "Authenticated users can create a school"
  on public.schools for insert to authenticated
  with check (true);

drop policy if exists "Users can create their school year"
  on public.school_years;
create policy "Users can create their school year"
  on public.school_years for insert to authenticated
  with check (
    school_id = public.current_school_id()
    or public.current_school_id() is null
  );

drop policy if exists "Users can create their first class"
  on public.classes;
create policy "Users can create their first class"
  on public.classes for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and (
      school_id = public.current_school_id()
      or public.current_school_id() is null
    )
  );
