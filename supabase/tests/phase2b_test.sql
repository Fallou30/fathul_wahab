-- Suite de phase2_test : 1 super admin, 2 Awa, 3 Modou. 4 = Fatou, nouvelle.
insert into auth.users values
  ('00000000-0000-0000-0000-000000000004', 'fatou@test', '{"full_name":"Fatou"}');
update profiles set status = 'accepted' where email = 'fatou@test';
insert into cells (name, leader_id) values ('Cellule F', '00000000-0000-0000-0000-000000000004');
update profiles set cell_id = (select id from cells where name = 'Cellule F')
  where email = 'fatou@test';

set role authenticated;

-- Fatou publie pour sa cellule seulement
set test.uid = '00000000-0000-0000-0000-000000000004';
insert into announcements (cell_id, title_fr)
  select id, 'Cellule F' from cells where name = 'Cellule F';
select expect_denied($q$ insert into announcements (cell_id, title_fr)
  select id, 'Intrus' from cells where name = 'Cellule A' $q$);
select expect_denied($q$ insert into announcements (title_fr) values ('À tous') $q$);
select expect_denied($q$ insert into announcements (duty, title_fr) values ('treasurer', 'Rôle') $q$);
select expect_denied($q$ update profiles set cell_id = null, duties = '{treasurer}' where id = auth.uid() $q$);
update profiles set lang = 'wo', notify_email = false where id = auth.uid();

-- Awa n'est pas de cette cellule ; Modou (dieuwrigne) publie pour un rôle
set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin assert (select count(*) from announcements where title_fr = 'Cellule F') = 0; end $$;
set test.uid = '00000000-0000-0000-0000-000000000003';
insert into announcements (duty, title_fr) values ('treasurer', 'Pour le trésorier');
select expect_denied($q$ insert into announcements (duty, cell_id, title_fr)
  select 'treasurer', id, 'Double' from cells limit 1 $q$);
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select count(*) from announcements where duty = 'treasurer') = 0;
end $$;

reset role;
do $$ begin
  assert (select count(*) from notifications
          where kind = 'announcement' and data ->> 'title_fr' = 'Cellule F') = 0,
    'l''auteur est seul dans sa cellule : personne à prévenir';
end $$;

-- Mois impossibles : janvier bloqué pour tous les volontaires
-- Les membres sans préférence sont volontaires par défaut : on les écarte.
insert into host_preferences (member_id, available)
select id, false from profiles on conflict (member_id) do nothing;
update host_preferences set blocked_months = '{1}';
set role authenticated;
set test.uid = '00000000-0000-0000-0000-000000000001';
select generate_planning(extract(year from current_date)::int + 2);
do $$
declare y int := extract(year from current_date)::int + 2;
begin
  assert (select count(*) from planning(y) where extract(month from day) = 1) = 0;
  assert (select count(*) from planning(y)) > 40, 'les autres mois sont remplis';
end $$;
reset role;
\echo 'TESTS PHASE 2B OK'
