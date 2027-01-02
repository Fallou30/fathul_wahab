-- Reporter ou annuler un dahira, même la veille, et nettoyer ce qui ne sert plus.

-- Un accueil prévu ce jour-là fait foi ; sinon le jour habituel, s'il n'est pas annulé.
create function public.is_dahira(d date) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select not skipped from hosting where day = d),
                  extract(isodow from d) = dahira_weekday())
$$;
create function public.dahira_today() returns boolean
language sql stable security definer set search_path = public as $$
  select is_dahira(current_date)
$$;

create or replace function public.can_mark(m uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select is_accepted() and (has_permission('manage_members') or has_duty('dieuwrigne')
    or exists (select 1 from profiles p join cells c on c.id = p.cell_id
               where p.id = m and c.leader_id = auth.uid())
    or (dahira_today()
        and exists (select 1 from attendance_takers where member_id = auth.uid())))
$$;

create or replace function public.stamp_attendance() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' and not is_dahira(new.day)
     and not exists (select 1 from attendance where day = new.day) then
    raise exception 'not_dahira_day';
  end if;
  if new.present then new.excused := false; end if;
  new.marked_by := auth.uid();
  return new;
end $$;

create or replace function public.my_weekly()
returns table (covered_until date, next_day date, next_covered boolean, pay_today boolean)
language sql stable security definer set search_path = public as $$
  select max(d), next_thursday(current_date),
    coalesce(bool_or(d = next_thursday(current_date)), false),
    dahira_today()
      and not exists (select 1 from payments p where p.member_id = auth.uid()
        and p.campaign_id is null and p.status = 'confirmed' and p.paid_on = current_date)
      and not coalesce(bool_or(d = current_date), false)
      and not exists (select 1 from payments p where p.member_id = auth.uid()
        and p.campaign_id is null and p.status = 'pending' and p.paid_on = current_date)
  from covered_thursdays(auth.uid()) d where is_accepted()
$$;

create function public.tell_everyone(p_text text) returns void
language sql security definer set search_path = public as $$
  insert into notifications (member_id, kind, data)
  select id, 'dahira_change', jsonb_build_object('title_fr', p_text)
  from profiles where status = 'accepted'
$$;

create function public.postpone_dahira(d date, new_day date) returns void
language plpgsql security definer set search_path = public as $$
declare old hosting;
begin
  if not can_plan() then raise exception 'not_allowed'; end if;
  select * into old from hosting where day = d and not skipped;
  if not found then raise exception 'unknown_day'; end if;
  if new_day < current_date or exists (select 1 from hosting where day = new_day) then
    raise exception 'day_taken';
  end if;
  insert into hosting (day, host_id, published) values (new_day, old.host_id, old.published);
  update hosting set skipped = true, host_id = null, confirmed = false, swap_requested = false
  where day = d;
  if old.published then
    perform tell_everyone('Dahira du ' || to_char(d, 'DD/MM') || ' reporté au '
                          || to_char(new_day, 'DD/MM'));
  end if;
end $$;

create function public.cancel_dahira(d date) returns void
language plpgsql security definer set search_path = public as $$
declare was_published boolean;
begin
  select published into was_published from hosting where day = d;
  perform skip_week(d); -- vérifie les droits et décale les hôtes suivants
  if was_published then
    perform tell_everyone('Dahira du ' || to_char(d, 'DD/MM') || ' annulé');
  end if;
end $$;

-- Les notifications de plus de trois mois ne servent plus.
create function public.tidy() returns void
language sql security definer set search_path = public as $$
  delete from notifications where created_at < now() - interval '90 days' and is_accepted()
$$;

-- Seulement une année terminée, après confirmation dans l'application.
create function public.delete_planning(y int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not can_plan() or y >= extract(year from current_date) then raise exception 'not_allowed'; end if;
  delete from hosting where extract(year from day) = y;
end $$;

revoke execute on function public.is_dahira(date), public.dahira_today(), public.tell_everyone(text),
  public.postpone_dahira(date, date), public.cancel_dahira(date), public.tidy(),
  public.delete_planning(int) from public, anon, authenticated;
grant execute on function public.is_dahira(date), public.dahira_today(),
  public.postpone_dahira(date, date), public.cancel_dahira(date), public.tidy(),
  public.delete_planning(int) to authenticated;
