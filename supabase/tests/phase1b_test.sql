-- Suite de phase1_test.sql : 1 = super admin, 3 = Modou (accepté), 2 = Awa (suspendue).
set role authenticated;

set test.uid = '00000000-0000-0000-0000-000000000001';
select decide_membership('00000000-0000-0000-0000-000000000002', 'accepted');
select set_admin('00000000-0000-0000-0000-000000000003', '', '{}');
insert into cells (name, leader_id) values ('Cellule A', '00000000-0000-0000-0000-000000000003');
select set_cell('00000000-0000-0000-0000-000000000002', (select id from cells));

-- Modou, responsable de cellule sans droit d'administration
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin
  assert (select count(*) from my_cell_members()) = 1;
  assert (select count(*) from profiles) = 1, 'pas d''accès aux autres fiches';
end $$;
select expect_denied($q$ select set_duties(auth.uid(), array['treasurer']) $q$);
select expect_denied($q$ select set_cell(auth.uid(), null) $q$);
select expect_denied($q$ insert into cells (name) values ('Cellule B') $q$);
select expect_denied($q$ update profiles set duties = array['treasurer'] where id = auth.uid() $q$);

-- Modou devient dieuwrigne du dahira : lecture, pas de décision
set test.uid = '00000000-0000-0000-0000-000000000001';
select set_duties('00000000-0000-0000-0000-000000000003', array['dieuwrigne']);
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin assert (select count(*) from profiles) = 3; end $$;
select expect_denied($q$ select decide_membership('00000000-0000-0000-0000-000000000002', 'suspended') $q$);

-- Awa, simple membre
set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) from my_cell_members()) = 0;
  assert (select count(*) from profiles) = 1;
end $$;

reset role;
\echo 'TESTS ROLES ET CELLULES OK'
