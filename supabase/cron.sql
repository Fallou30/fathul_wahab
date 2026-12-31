-- À exécuter une fois dans Supabase, après 0003 : rappels chaque jour à 9 h (heure de Dakar = UTC).
create extension if not exists pg_cron;
select cron.schedule('fw-rappels', '0 9 * * *', 'select public.run_reminders()');
