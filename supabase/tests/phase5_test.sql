-- Suite de phase4 : 1 super admin, 3 Modou (collecteur), 4 Fatou (simple membre).
reset role;
update profiles set duties = '{}' where id = '00000000-0000-0000-0000-000000000003';
update profiles set cell_id = null where id = '00000000-0000-0000-0000-000000000004';
update cells set leader_id = null;
delete from attendance;
delete from notifications;
-- Le dahira est placé aujourd'hui pour rendre les essais indépendants de la date.
update money_settings set dahira_weekday = extract(isodow from current_date)::int;
do $$ begin
  assert (select weekday from reminder_rules where clip = 'thursday')
       = extract(isodow from current_date - 1)::int, 'le rappel suit la veille';
end $$;
delete from payments;
set role authenticated;

-- Présences : une personne désignée pointe tout le monde et on voit qui a noté
set test.uid = '00000000-0000-0000-0000-000000000004';
select expect_denied($q$ insert into attendance values (current_date,
  '00000000-0000-0000-0000-000000000003', true) $q$);
select expect_denied($q$ insert into attendance_takers values (auth.uid()) $q$);
set test.uid = '00000000-0000-0000-0000-000000000001';
insert into attendance_takers values ('00000000-0000-0000-0000-000000000004');
set test.uid = '00000000-0000-0000-0000-000000000004';
insert into attendance (day, member_id, present, excused)
  values (current_date, '00000000-0000-0000-0000-000000000003', false, true);
do $$ begin assert (select excused and marked_by = auth.uid() from attendance); end $$;
select expect_denied($q$ insert into attendance (day, member_id, present) values
  (current_date - 1, '00000000-0000-0000-0000-000000000001', true) $q$);

-- Collecteur choisi parmi les membres : le rôle suit, le numéro est fictif
select expect_denied($q$ insert into collectors values (auth.uid(), '700000000') $q$);
set test.uid = '00000000-0000-0000-0000-000000000001';
insert into collectors values ('00000000-0000-0000-0000-000000000003', '700000002');
do $$ begin assert (select 'collector' = any (duties) from profiles
  where id = '00000000-0000-0000-0000-000000000003'); end $$;

-- « Payer » disparaît dès l'envoi signalé
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select pay_today from my_weekly());
  assert (select count(*) from collector_list()) = 1;
end $$;
select declare_payment(gen_random_uuid(), null, 100, 'wave', '',
  '00000000-0000-0000-0000-000000000003');
do $$ begin assert not (select pay_today from my_weekly()); end $$;

-- Sass réservé aux femmes ; adiya sans montant
update profiles set gender = 'f' where id = auth.uid();
set test.uid = '00000000-0000-0000-0000-000000000001';
select set_gender('00000000-0000-0000-0000-000000000003', 'm');
select expect_denied($q$ insert into campaigns (title, kind) values ('Sans montant', 'sass') $q$);
select expect_denied($q$ insert into campaigns (title, kind, amount) values ('Avec', 'adiya', 100) $q$);
insert into campaigns (id, title, kind, amount, gender)
  values ('20000000-0000-0000-0000-000000000001', 'Tenues', 'sass', 1000, 'f');
set test.uid = '00000000-0000-0000-0000-000000000003';
select expect_denied($q$ select declare_payment(gen_random_uuid(),
  '20000000-0000-0000-0000-000000000001', 1000, 'wave', '') $q$);
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin assert (select expected = 1 from campaign_summary() where title = 'Tenues'); end $$;

-- Le versement n'est confirmé que par une personne qui a le rôle de trésorier
set test.uid = '00000000-0000-0000-0000-000000000003';
insert into handovers (amount, campaign_id) values (300, '20000000-0000-0000-0000-000000000001');
set test.uid = '00000000-0000-0000-0000-000000000001';
update handovers set confirmed_by = auth.uid() where amount = 300;
do $$ begin assert (select confirmed_by is null from handovers where amount = 300),
  'super admin sans le rôle de trésorier'; end $$;
reset role;
update profiles set duties = array['treasurer'] where id = '00000000-0000-0000-0000-000000000001';
set role authenticated;
update handovers set confirmed_by = auth.uid() where amount = 300;
do $$ begin assert (select confirmed_by is not null from handovers where amount = 300); end $$;
reset role;
\echo 'TESTS PHASE 5 OK'
