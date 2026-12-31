\set ON_ERROR_STOP on

-- Exécute une requête et vérifie qu'elle est refusée.
create function public.expect_denied(q text) returns void language plpgsql as $$
begin
  begin
    execute q;
  exception when others then return;
  end;
  raise exception 'AURAIT DU ETRE REFUSE : %', q;
end $$;
grant execute on function public.expect_denied(text) to authenticated;

insert into auth.users values
  ('00000000-0000-0000-0000-000000000001', 'super@test', '{"full_name":"Super","consent":"true"}'),
  ('00000000-0000-0000-0000-000000000002', 'awa@test', '{"full_name":"Awa","phone":"770000000","status":"accepted","is_super_admin":true}'),
  ('00000000-0000-0000-0000-000000000003', 'modou@test', '{"full_name":"Modou"}');
update profiles set is_super_admin = true, status = 'accepted' where email = 'super@test';

do $$ begin
  assert (select status = 'pending' and not is_super_admin from profiles where email = 'awa@test'),
    'les métadonnées du téléphone ne doivent donner aucun droit';
end $$;

set role authenticated;

-- Awa, en attente
set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) from profiles) = 1, 'un membre ne voit que sa fiche';
  assert (select count(*) from commissions) = 0, 'en attente : rien';
  assert (select count(*) from member_directory()) = 0, 'en attente : pas d''annuaire';
end $$;
select expect_denied($q$ update profiles set status = 'accepted' where id = auth.uid() $q$);
select expect_denied($q$ update profiles set is_super_admin = true where id = auth.uid() $q$);
select expect_denied($q$ select decide_membership(auth.uid(), 'accepted') $q$);
update profiles set neighbourhood = 'Médina' where id = auth.uid();

-- Le super admin accepte Awa et Modou
set test.uid = '00000000-0000-0000-0000-000000000001';
select decide_membership('00000000-0000-0000-0000-000000000002', 'accepted');
select decide_membership('00000000-0000-0000-0000-000000000003', 'accepted');
insert into commission_members
  select id, '00000000-0000-0000-0000-000000000002', 'head' from commissions where name = 'Sociale';

-- Awa, dieuwrigne de la commission sociale
set test.uid = '00000000-0000-0000-0000-000000000002';
insert into commission_members
  select id, '00000000-0000-0000-0000-000000000003', 'member' from commissions where name = 'Sociale';
select expect_denied($q$ insert into commission_members
  select id, '00000000-0000-0000-0000-000000000003', 'member' from commissions where name = 'Finances' $q$);
select expect_denied($q$ insert into commissions (name) values ('Autre') $q$);
select expect_denied($q$ select set_admin(auth.uid(), 'x', array['manage_members']) $q$);
do $$ begin assert (select count(*) from member_directory()) = 3; end $$;

-- Modou devient administrateur des adhésions, sans pouvoir toucher au super admin
set test.uid = '00000000-0000-0000-0000-000000000001';
select set_admin('00000000-0000-0000-0000-000000000003', 'Secrétaire', array['manage_members']);
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin assert (select count(*) from profiles) = 3; end $$;
select expect_denied($q$ select decide_membership('00000000-0000-0000-0000-000000000001', 'suspended') $q$);
select decide_membership('00000000-0000-0000-0000-000000000002', 'suspended');

-- Awa suspendue perd ses accès, même comme dieuwrigne
set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) from commissions) = 0;
  assert not is_commission_head((select id from commissions limit 1));
end $$;

reset role;
\echo 'TOUS LES TESTS PASSENT'
