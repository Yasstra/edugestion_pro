drop policy if exists "Teachers and admins can update lesson plan approval"
  on public.lesson_plans;
drop policy if exists "Teachers can update their lesson plans"
  on public.lesson_plans;

create policy "Teachers and school admins update lesson plans"
  on public.lesson_plans for update to authenticated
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
  )
  with check (
    (
      teacher_id = auth.uid()
      and exists (
        select 1 from public.classes c
        where c.id = lesson_plans.class_id
          and c.teacher_id = auth.uid()
      )
    )
    or (
      public.is_school_admin()
      and exists (
        select 1 from public.classes c
        where c.id = lesson_plans.class_id
          and c.school_id = public.current_school_id()
      )
    )
  );

create policy "School admins read submitted lesson plan resources"
  on public.lesson_plan_resources for select to authenticated
  using (
    public.is_school_admin()
    and exists (
      select 1
      from public.lesson_plans lp
      join public.classes c on c.id = lp.class_id
      where lp.id = lesson_plan_resources.lesson_plan_id
        and lp.approval_status = 'submitted'
        and c.school_id = public.current_school_id()
    )
  );

create policy "School admins read resources linked to submitted plans"
  on public.resources for select to authenticated
  using (
    public.is_school_admin()
    and exists (
      select 1
      from public.lesson_plan_resources lpr
      join public.lesson_plans lp on lp.id = lpr.lesson_plan_id
      join public.classes c on c.id = lp.class_id
      where lpr.resource_id = resources.id
        and lp.approval_status = 'submitted'
        and c.school_id = public.current_school_id()
    )
  );

create or replace function public.guard_lesson_plan_approval()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  content_changed boolean;
begin
  content_changed :=
    (to_jsonb(new) - array[
      'approval_status',
      'approval_comment',
      'submitted_at',
      'reviewed_at',
      'reviewed_by',
      'updated_at'
    ]) is distinct from (to_jsonb(old) - array[
      'approval_status',
      'approval_comment',
      'submitted_at',
      'reviewed_at',
      'reviewed_by',
      'updated_at'
    ]);

  if public.is_school_admin() then
    if old.approval_status <> 'submitted'
      or new.approval_status not in ('approved', 'changes_requested') then
      raise exception 'School admins can only review submitted lesson plans';
    end if;
    if new.approval_status = 'changes_requested'
      and coalesce(nullif(btrim(new.approval_comment), ''), '') = '' then
      raise exception 'A correction request requires a comment';
    end if;

    if new.submitted_at is distinct from old.submitted_at or content_changed then
      raise exception 'School admins cannot edit lesson plan content during review';
    end if;

    new.reviewed_at := now();
    new.reviewed_by := auth.uid();
    return new;
  end if;

  if new.approval_status is distinct from old.approval_status then
    if old.approval_status in ('draft', 'changes_requested')
      and new.approval_status = 'submitted' then
      new.submitted_at := now();
      new.approval_comment := null;
      new.reviewed_at := null;
      new.reviewed_by := null;
    elsif old.approval_status = 'approved'
      and new.approval_status = 'draft' then
      new.submitted_at := null;
      new.approval_comment := null;
      new.reviewed_at := null;
      new.reviewed_by := null;
    else
      raise exception 'Teachers can only submit draft or corrected lesson plans';
    end if;
  elsif old.approval_status = 'submitted' and content_changed then
    raise exception 'Submitted lesson plans cannot be changed before review';
  elsif old.approval_status = 'approved' and content_changed then
    raise exception 'Approved lesson plans must be reopened before editing';
  elsif new.approval_comment is distinct from old.approval_comment
    or new.submitted_at is distinct from old.submitted_at
    or new.reviewed_at is distinct from old.reviewed_at
    or new.reviewed_by is distinct from old.reviewed_by then
    raise exception 'Approval metadata can only be changed by submitting or reviewing a plan';
  end if;

  return new;
end;
$$;

drop trigger if exists lesson_plans_guard_approval on public.lesson_plans;
create trigger lesson_plans_guard_approval
  before update on public.lesson_plans
  for each row execute function public.guard_lesson_plan_approval();

create index if not exists lesson_plans_pending_review_idx
  on public.lesson_plans (class_id, submitted_at)
  where approval_status = 'submitted';
