-- A grade must belong to a student in the assessment's class and stay within
-- the assessment's score range, even when a client bypasses the UI.
drop policy if exists "Teachers manage grades in their assessments"
  on public.grades;

create policy "Teachers manage grades in their class assessments"
  on public.grades for all to authenticated
  using (
    exists (
      select 1
      from public.assessments a
      join public.students s on s.class_id = a.class_id
      where a.id = grades.assessment_id
        and a.teacher_id = auth.uid()
        and s.id = grades.student_id
    )
  )
  with check (
    exists (
      select 1
      from public.assessments a
      join public.students s on s.class_id = a.class_id
      where a.id = grades.assessment_id
        and a.teacher_id = auth.uid()
        and s.id = grades.student_id
    )
  );

create or replace function public.enforce_grade_boundaries()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_assessment_class_id uuid;
  v_student_class_id uuid;
  v_max_score numeric;
begin
  select a.class_id, a.max_score
  into v_assessment_class_id, v_max_score
  from public.assessments a
  where a.id = new.assessment_id;

  if not found then
    raise exception 'assessment_not_available';
  end if;

  select s.class_id
  into v_student_class_id
  from public.students s
  where s.id = new.student_id;

  if not found or v_student_class_id is distinct from v_assessment_class_id then
    raise exception 'student_not_in_assessment_class';
  end if;

  if new.score < 0 or new.score > v_max_score then
    raise exception 'grade_out_of_range';
  end if;

  return new;
end;
$$;

drop trigger if exists grades_enforce_boundaries on public.grades;
create trigger grades_enforce_boundaries
  before insert or update on public.grades
  for each row execute function public.enforce_grade_boundaries();
