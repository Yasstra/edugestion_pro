alter table public.lesson_plans
  add column if not exists approval_status text not null default 'draft',
  add column if not exists approval_comment text,
  add column if not exists submitted_at timestamptz,
  add column if not exists reviewed_at timestamptz,
  add column if not exists reviewed_by uuid references public.profiles(id);

alter table public.lesson_plans
  add constraint lesson_plans_approval_status_check
  check (approval_status in ('draft', 'submitted', 'approved', 'changes_requested'));

drop policy if exists "Teachers can read their lesson plans" on public.lesson_plans;
create policy "School members can read lesson plans"
  on public.lesson_plans for select to authenticated
  using (
    teacher_id = auth.uid()
    or (
      public.is_school_admin()
      and exists (
        select 1 from public.classes c
        where c.id = lesson_plans.class_id
          and c.school_id = public.current_school_id()
      )
    )
  );

drop policy if exists "Teachers can update their lesson plans" on public.lesson_plans;
create policy "Teachers and admins can update lesson plan approval"
  on public.lesson_plans for update to authenticated
  using (
    teacher_id = auth.uid() or public.is_school_admin()
  )
  with check (
    teacher_id = auth.uid() or public.is_school_admin()
  );
