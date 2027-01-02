-- Suite de phase1b : 1 super admin, 2 Awa (dieuwrigne de la commission Sociale),
-- 3 Modou (dieuwrigne du dahira).
set role authenticated;

-- Awa : préférences, et annonce pour SA commission seulement
set test.uid = '00000000-0000-0000-0000-000000000002';
insert into host_preferences (available, address) values (true, 'Villa 1');
insert into announcements (commission_id, title_fr)
  select id, 'Réunion sociale' from commissions where key = 'social';
select expect_denied($q$ insert into announcements (title_fr) values ('À tous') $q$);
select expect_denied($q$ insert into announcements (commission_id, title_fr)
  select id, 'Intrus' from commissions where key = 'finances' $q$);
select expect_denied($q$ select generate_planning(extract(year from current_date)::int + 1) $q$);
select expect_denied($q$ select run_reminders() $q$);
select expect_denied($q$ insert into notifications (member_id, kind) values (auth.uid(), 'x') $q$);

-- Modou publie pour tout le dahira
set test.uid = '00000000-0000-0000-0000-000000000003';
insert into host_preferences (available) values (true);
insert into announcements (title_fr, event_at) values ('Grand programme', now() + interval '1 day');

set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) from announcements) = 2;
  assert (select count(*) from notifications where kind = 'announcement') = 1;
end $$;

-- Le super admin établit le planning de l'an prochain
set test.uid = '00000000-0000-0000-0000-000000000001';
-- Tout membre accueille par défaut : on écarte les autres pour ce scénario.
reset role;
insert into host_preferences (member_id, available)
select id, false from profiles
where id not in ('00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000003')
on conflict (member_id) do update set available = false;
set role authenticated;
select generate_planning(extract(year from current_date)::int + 1);
set test.uid = '00000000-0000-0000-0000-000000000002';
do $$ begin
  assert (select count(*) from planning(extract(year from current_date)::int + 1)) = 0,
    'un brouillon reste invisible';
end $$;
set test.uid = '00000000-0000-0000-0000-000000000001';
select publish_planning(extract(year from current_date)::int + 1);

do $$
declare y int := extract(year from current_date)::int + 1; first date; second uuid; lead uuid;
begin
  assert (select count(*) from planning(y)) in (52, 53);
  assert (select count(*) from planning(y) where host_id = '00000000-0000-0000-0000-000000000002')
    between 26 and 27, 'deux hôtes disponibles : moitié chacun';
  select day, host_id into first, lead from planning(y) order by day limit 1;
  select host_id into second from planning(y) order by day offset 1 limit 1;
  assert lead <> second, 'alternance';
  perform skip_week(first);
  assert (select skipped and host_id is null from planning(y) where day = first);
  assert (select host_id from planning(y) where day = first + 7) = lead, 'décalage';
  assert (select host_id from planning(y) where day = first + 14) = second;
end $$;

-- Seul l'hôte confirme son tour
set test.uid = '00000000-0000-0000-0000-000000000002';
select respond_hosting((select day from planning(extract(year from current_date)::int + 1)
  where host_id = auth.uid() limit 1), false);
select expect_denied($q$ select respond_hosting(
  (select day from planning(extract(year from current_date)::int + 1)
   where host_id <> auth.uid() limit 1), false) $q$);

reset role;
-- Rappels : exécutés deux fois, sans doublon
select run_reminders();
select run_reminders();
-- Le tour testé est rapproché : un hôte n'est prévenu que deux mois avant au plus (0015),
-- et le planning de l'an prochain peut être plus loin que cela.
delete from notifications where kind = 'host_reminder';
delete from hosting where day = current_date + 14
  and day <> (select min(day) from hosting where host_id is not null);
update hosting set day = current_date + 14
  where day = (select min(day) from hosting where host_id is not null);
select run_reminders(current_date + 7);
do $$ begin
  assert (select count(*) from notifications where kind = 'event_reminder') = 3;
  assert (select count(*) from notifications where kind = 'host_reminder') = 1;
end $$;
\echo 'TESTS PHASE 2 OK'
