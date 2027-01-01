-- Suite de phase2b : 1 super admin, 2 Awa (commission Sociale), 3 Modou (dieuwrigne), 4 Fatou.
set role authenticated;

-- Validation : l'annonce d'une responsable attend le dieuwrigne ou un administrateur
set test.uid = '00000000-0000-0000-0000-000000000004';
insert into announcements (cell_id, title_fr, status, urgent)
  select id, 'À valider', 'published', true from cells where name = 'Cellule F';
do $$ begin
  assert (select status = 'pending' and not urgent from announcements where title_fr = 'À valider');
end $$;
select expect_denied($q$ select decide_announcement(
  (select id from announcements where title_fr = 'À valider'), true) $q$);
set test.uid = '00000000-0000-0000-0000-000000000003';
do $$ begin assert (select count(*) from notifications where kind = 'approval') > 0; end $$;
select decide_announcement((select id from announcements where title_fr = 'À valider'), false, 'non');
set test.uid = '00000000-0000-0000-0000-000000000004';
do $$ begin
  assert (select status from announcements where title_fr = 'À valider') = 'rejected';
  assert (select count(*) from notifications where kind = 'rejected') = 1;
end $$;

-- Le bureau fixe la disponibilité : le membre ne peut plus se retirer
set test.uid = '00000000-0000-0000-0000-000000000001';
select set_hosting('00000000-0000-0000-0000-000000000004', true, '{}', 'Chez Fatou', true);
set test.uid = '00000000-0000-0000-0000-000000000004';
insert into host_preferences (member_id, available, blocked_months, address)
  values (auth.uid(), false, '{1,2}', 'Nouvelle adresse')
  on conflict (member_id) do update set available = excluded.available,
    blocked_months = excluded.blocked_months, address = excluded.address;
update host_preferences set locked = false where member_id = auth.uid();
do $$ begin
  assert (select available and locked and blocked_months = '{}' and address = 'Nouvelle adresse'
          from host_preferences where member_id = auth.uid()), 'disponibilité fixée';
end $$;
select expect_denied($q$ select set_hosting(auth.uid(), false, '{}', '', false) $q$);
select expect_denied($q$ select delete_member('00000000-0000-0000-0000-000000000002') $q$);
do $$ begin
  assert (select count(*) from reminder_rules) = 0, 'rappels réservés au bureau';
  assert (select count(*) from member_directory() where phone <> '') = 0, 'numéros masqués';
end $$;

set test.uid = '00000000-0000-0000-0000-000000000001';
select expect_denied($q$ select delete_my_account() $q$);
reset role;

-- Rappel réglable (une seule fois) et événement répété
do $$
declare wed date := date_trunc('week', current_date)::date + 9;
begin
  perform run_reminders(wed, 17);
  assert (select count(*) from notifications where kind = 'rule') = 0, 'pas avant l''heure';
  delete from hosting where day = wed + 1;
  perform run_reminders(wed, 18);
  perform run_reminders(wed, 19);
  assert (select count(*) from notifications where kind = 'rule')
       = (select count(*) from profiles where status = 'accepted');
end $$;
update announcements set event_at = now() - interval '2 days', repeats = 'weekly'
  where title_fr = 'Grand programme';
select run_reminders();
do $$ begin
  assert (select event_at::date = current_date + 5 from announcements where title_fr = 'Grand programme');
end $$;

-- Suppression d'un compte : ses annonces restent, sans auteur
set role authenticated;
set test.uid = '00000000-0000-0000-0000-000000000002';
select delete_my_account();
reset role;
do $$ begin
  assert not exists (select 1 from profiles where id = '00000000-0000-0000-0000-000000000002');
  assert (select author_id is null from announcements where title_fr = 'Réunion sociale');
end $$;
\echo 'TESTS PHASE 2C OK'
