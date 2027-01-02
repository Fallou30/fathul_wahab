reset role;
set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000003';
select ensure_planning();
do $$ begin
  assert (select count(*) > 0 from planning(extract(year from current_date + 20)::int)
          where day >= current_date and published);
end $$;
reset role;
update profiles set is_super_admin = false, permissions = array['manage_members']
where id = '9a000000-0000-0000-0000-000000000001';
set role authenticated;
set test.uid = '9a000000-0000-0000-0000-000000000001';
select admin_update_profile('9a000000-0000-0000-0000-000000000003', 'Nom corrigé', '+221770000111', 'Mbour', 'f');
reset role;
do $$ begin
  assert (select gender = 'f' from profiles where id = '9a000000-0000-0000-0000-000000000003');
end $$;
set test.uid = '';
\echo 'TESTS ACCUEIL ET PROFIL OK'
