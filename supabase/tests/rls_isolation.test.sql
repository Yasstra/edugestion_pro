begin;
select plan(3);

select has_table('public', 'school_invitations', 'table des invitations presente');
select has_function('public', 'join_school_with_code', array['text'], 'rejoindre par code');
select has_function('public', 'consume_ai_quota', array['integer'], 'quota IA');

select * from finish();
rollback;
