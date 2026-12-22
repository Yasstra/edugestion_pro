begin;
select plan(4);

-- Tables et fonctions de base presentes
select has_table('public', 'schools', 'table schools presente');
select has_table('public', 'students', 'table students presente');
select has_function(
  'public', 'current_school_id', array[]::text[],
  'fonction current_school_id presente'
);

-- current_school_id est null quand aucun profil ne correspond a l utilisateur
-- (verifie que la fonction lie bien auth.uid() aux profils)
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-000000000000')::text,
  true
);
select is(
  public.current_school_id(),
  null,
  'current_school_id est nul sans profil associe'
);

select * from finish();
rollback;
