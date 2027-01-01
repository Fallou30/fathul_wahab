-- Suite de phase3 : 1 super admin, 3 Modou (collecteur ici), 4 Fatou (simple membre).
reset role;
update profiles set duties = array['collector'] where id = '00000000-0000-0000-0000-000000000003';
update profiles set duties = '{}' where id = '00000000-0000-0000-0000-000000000004';
delete from notifications;
set role authenticated;

-- Seul le super admin règle les numéros (ici des numéros fictifs)
set test.uid = '00000000-0000-0000-0000-000000000004';
update money_settings set collector_wave = '700000000';
do $$ begin assert (select collector_wave from money_settings) = ''; end $$;
set test.uid = '00000000-0000-0000-0000-000000000001';
update money_settings set collector_wave = '700000000', treasurer_wave = '700000001';

-- Fatou envoie 500 F : en attente, rien de couvert tant que le collecteur n'a pas confirmé
set test.uid = '00000000-0000-0000-0000-000000000004';
select declare_payment('10000000-0000-0000-0000-000000000001', null, 500, 'wave', 'T1');
select declare_payment('10000000-0000-0000-0000-000000000001', null, 500, 'wave', 'T1');
do $$ begin
  assert (select count(*) from payments) = 1, 'un envoi répété ne compte qu''une fois';
  assert not (select next_covered from my_weekly());
end $$;
select expect_denied($q$ select decide_payment((select id from payments), true) $q$);
select expect_denied($q$ select record_payment(gen_random_uuid(), auth.uid(), null, 100, 'cash') $q$);
select expect_denied($q$ select declare_payment(gen_random_uuid(), null, 100, 'cash', '') $q$);
select expect_denied($q$ select declare_payment(gen_random_uuid(), null, 0, 'wave', '') $q$);
select expect_denied($q$ update payments set status = 'confirmed' $q$);
select expect_denied($q$ insert into handovers (amount) values (100) $q$);
do $$ begin assert (select count(*) from thursday_list(current_date)) = 0, 'réservé au collecteur'; end $$;

-- Le collecteur confirme : les 5 prochains jeudis sont payés
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin assert (select count(*) from notifications where kind = 'payment_declared') = 1; end $$;
select decide_payment((select id from payments), true);
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ declare first date; begin
  first := current_date + ((4 - extract(isodow from current_date)::int + 7) % 7);
  assert (select next_covered from my_weekly());
  assert (select covered_until from my_weekly()) = first + 28, '500 F = 5 jeudis';
  assert (select count(*) from notifications where kind = 'payment_confirmed') = 1;
end $$;

-- Espèces notées par le collecteur, puis annulées avec un motif
set test.uid = '00000000-0000-0000-0000-000000000003';
select record_payment('10000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000004', null, 250, 'cash');
do $$ declare first date; begin
  first := current_date + ((4 - extract(isodow from current_date)::int + 7) % 7);
  assert (select covered_until from thursday_list(first)
          where member_id = '00000000-0000-0000-0000-000000000004') = first + 42, '750 F = 7 jeudis';
  assert (select sum(cash) = 250 and sum(mobile) in (0, 500) from thursday_list(first));
end $$;
select expect_denied($q$ select cancel_payment(
  (select id from payments where method = 'cash'), '') $q$);
select cancel_payment((select id from payments where method = 'cash'), 'erreur de saisie');
insert into handovers (amount) values (500);
select expect_denied($q$ insert into campaigns (title) values ('Interdit') $q$);
update handovers set confirmed_by = auth.uid();
do $$ begin assert (select confirmed_by is null from handovers), 'le collecteur ne confirme pas'; end $$;

-- Collecte avec un sass, réservée au trésorier (ou super admin)
set test.uid = '00000000-0000-0000-0000-000000000001';
update handovers set confirmed_by = auth.uid();
insert into campaigns (title, amount, goal) values ('Magal', 5000, 100000);
select record_payment(gen_random_uuid(), '00000000-0000-0000-0000-000000000003',
  (select id from campaigns), 5000, 'om');
insert into expenses (campaign_id, label, amount) select id, 'Riz', 2000 from campaigns;
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select collected = 5000 and spent = 2000 and my_paid = 0 from campaign_summary());
  assert (select count(*) from notifications where kind = 'campaign') = 1;
  assert (select count(*) from payments where campaign_id is not null) = 0, 'paiements privés';
  assert (select count(*) from expenses) = 0;
  assert (select count(*) from money_totals()) = 0;
end $$;
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin assert (select count(*) from payments where campaign_id is not null) = 1, 'le sien'; end $$;

-- Le rappel des 100 francs n'est pas envoyé à qui a payé
reset role;
delete from notifications;
delete from hosting where day > current_date;
do $$ declare wed date := current_date + ((3 - extract(isodow from current_date)::int + 7) % 7); begin
  perform run_reminders(wed, 18);
  assert exists (select 1 from notifications where kind = 'rule'
                 and member_id = '00000000-0000-0000-0000-000000000003');
  assert not exists (select 1 from notifications where kind = 'rule'
                     and member_id = '00000000-0000-0000-0000-000000000004');
end $$;

-- Le bureau : nommé par le super admin, visible par tous
set role authenticated;
set test.uid = '00000000-0000-0000-0000-000000000003';
select expect_denied($q$ insert into bureau (member_id, title) values (auth.uid(), 'Président') $q$);
set test.uid = '00000000-0000-0000-0000-000000000001';
insert into bureau (member_id, title) values ('00000000-0000-0000-0000-000000000003', 'Président');
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin assert (select title from bureau) = 'Président'; end $$;
reset role;
\echo 'TESTS PHASE 4 OK'
