-- Migration 030 : les insertions de structure (année/classe) exigent une
-- école courante. Avant, un compte sans école pouvait créer des années ou
-- classes dans n'importe quel school_id. Le paramétrage initial passe par
-- create_initial_workspace (SECURITY DEFINER), donc ce contrôle ne le bloque pas.
drop policy if exists "Users can create their school year"
  on public.school_years;
create policy "Users can create their school year"
  on public.school_years for insert to authenticated
  with check (school_id = public.current_school_id());

drop policy if exists "Users can create their first class"
  on public.classes;
create policy "Users can create their first class"
  on public.classes for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and school_id = public.current_school_id()
  );