-- À exécuter une fois dans Supabase, après 0009 : rappels vérifiés chaque heure (Dakar = UTC).
create extension if not exists pg_cron;
select cron.schedule('fw-rappels', '0 * * * *',
  'select public.run_reminders(current_date, extract(hour from now())::int)');
-- Rappel des tâches la veille de l'échéance (après 0010).
select cron.schedule('fw-taches', '0 9 * * *', 'select public.run_task_reminders()');
