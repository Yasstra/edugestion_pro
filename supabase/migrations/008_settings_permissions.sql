create policy "School admins can update their school"
  on public.schools for update to authenticated
  using (
    id = public.current_school_id()
    and (
      public.is_school_admin()
      or exists (
        select 1
        from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  )
  with check (
    id = public.current_school_id()
    and (
      public.is_school_admin()
      or exists (
        select 1
        from public.classes c
        where c.school_id = public.current_school_id()
          and c.teacher_id = auth.uid()
      )
    )
  );
