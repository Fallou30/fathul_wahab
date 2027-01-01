-- Phase 4 : cotisations, collecte du jeudi, caisse, et bureau du dahira.
-- À exécuter après 0010, une seule fois.
-- L'application ne touche jamais à l'argent : elle note qui a envoyé ou remis quoi.

-- ===== Numéros et montant du jeudi (saisis dans l'application par le super admin) =====
create table public.money_settings (
  id boolean primary key default true check (id),
  weekly_amount int not null default 100 check (weekly_amount between 1 and 100000),
  collector_name text not null default '',
  collector_wave text not null default '',
  treasurer_name text not null default '',
  treasurer_wave text not null default '',
  treasurer_om text not null default ''
);
insert into public.money_settings default values;
alter table public.money_settings enable row level security;
revoke all on public.money_settings from anon, authenticated;
grant select, update on public.money_settings to authenticated;
create policy money_read on public.money_settings for select to authenticated
  using (public.is_accepted());
create policy money_write on public.money_settings for update to authenticated
  using (public.is_super_admin()) with check (public.is_super_admin());

-- Trésorier : toute la caisse. Collecteur : les 100 F du jeudi. Commissaire : lecture seule.
create function public.can_treasure() returns boolean
language sql stable security definer set search_path = public as $$
  select is_super_admin() or has_duty('treasurer')
$$;
create function public.can_collect() returns boolean
language sql stable security definer set search_path = public as $$
  select can_treasure() or has_duty('collector')
$$;
create function public.can_audit() returns boolean
language sql stable security definer set search_path = public as $$
  select can_treasure() or has_duty('auditor')
$$;

-- ===== Collectes : sass, adiya ou projet, pour tous, une commission, une cellule ou un rôle =====
create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 1),
  details text not null default '',
  kind text not null default 'sass' check (kind in ('sass', 'adiya', 'project')),
  goal int check (goal > 0),
  amount int check (amount > 0),  -- montant attendu par membre (le sass), facultatif
  due date,
  beneficiary text not null default '',
  commission_id uuid references public.commissions (id) on delete cascade,
  cell_id uuid references public.cells (id) on delete cascade,
  duty text,
  closed boolean not null default false,
  created_by uuid default auth.uid() references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  check (num_nonnulls(commission_id, cell_id, duty) <= 1)
);

create function public.in_audience(c uuid, g uuid, d text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from audience(c, g, d) a where a = auth.uid())
$$;

alter table public.campaigns enable row level security;
revoke all on public.campaigns from anon, authenticated;
grant select, insert on public.campaigns to authenticated;
grant update (title, details, goal, amount, due, beneficiary, closed) on public.campaigns to authenticated;
create policy campaigns_read on public.campaigns for select to authenticated
  using (public.can_audit() or public.in_audience(commission_id, cell_id, duty));
create policy campaigns_add on public.campaigns for insert to authenticated
  with check (public.can_treasure() and created_by = auth.uid());
create policy campaigns_change on public.campaigns for update to authenticated
  using (public.can_treasure()) with check (public.can_treasure());

create function public.notify_campaign() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into notifications (member_id, kind, data)
  select a, 'campaign', jsonb_build_object('title_fr', new.title)
  from audience(new.commission_id, new.cell_id, new.duty) a
  where a is distinct from auth.uid();
  return new;
end $$;
create trigger campaigns_notify after insert on public.campaigns
  for each row execute function public.notify_campaign();

-- ===== Paiements. Aucun n'est supprimé : on refuse ou on annule, avec un motif. =====
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  -- Fixé par le téléphone : un envoi répété (réseau coupé) ne compte pas deux fois.
  request_id uuid not null unique,
  campaign_id uuid references public.campaigns (id),  -- vide = les 100 F du jeudi
  member_id uuid references public.profiles (id) on delete set null,
  amount int not null check (amount between 1 and 5000000),
  method text not null check (method in ('wave', 'om', 'cash')),
  reference text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'confirmed', 'rejected', 'cancelled')),
  unit int not null,  -- montant du jeudi au moment du paiement
  paid_on date not null default current_date,
  recorded_by uuid references public.profiles (id) on delete set null,
  decided_by uuid references public.profiles (id) on delete set null,
  note text not null default '',
  created_at timestamptz not null default now()
);
create index payments_member on public.payments (member_id, campaign_id, status);
create index payments_day on public.payments (paid_on);

alter table public.payments enable row level security;
revoke all on public.payments from anon, authenticated;
grant select on public.payments to authenticated;
create policy payments_read on public.payments for select to authenticated
  using ((member_id = auth.uid() and public.is_accepted())
         or public.can_audit()
         or (campaign_id is null and public.can_collect()));

-- Prévient les personnes d'un rôle ; s'il n'y en a pas, les super admins.
create function public.notify_money(d text, data jsonb) returns void
language sql security definer set search_path = public as $$
  insert into notifications (member_id, kind, data)
  select p.id, 'payment_declared', data from profiles p
  where p.status = 'accepted' and p.id is distinct from auth.uid()
    and case when exists (select 1 from profiles x where x.status = 'accepted' and d = any (x.duties))
             then d = any (p.duties) else p.is_super_admin end
$$;

create function public.payment_label(p public.payments) returns text
language sql stable security definer set search_path = public as $$
  select p.amount || ' F' || coalesce(' · ' || (select title from campaigns where id = p.campaign_id), '')
$$;

create function public.check_payment(p_campaign uuid, p_amount int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_amount is null or p_amount < 1 or p_amount > 5000000
     or (p_campaign is null and p_amount > 100000) then
    raise exception 'bad_amount';
  end if;
  if p_campaign is not null and not exists (
      select 1 from campaigns where id = p_campaign and not closed) then
    raise exception 'closed';
  end if;
end $$;

-- Le membre dit « j'ai envoyé ». Le collecteur ou le trésorier vérifie sur son Wave.
create function public.declare_payment(p_request uuid, p_campaign uuid, p_amount int,
                                       p_method text, p_reference text) returns void
language plpgsql security definer set search_path = public as $$
declare added payments;
begin
  if not is_accepted() or p_method not in ('wave', 'om') then raise exception 'not_allowed'; end if;
  if exists (select 1 from payments where request_id = p_request) then return; end if;
  perform check_payment(p_campaign, p_amount);
  if p_campaign is not null and not exists (select 1 from campaigns c
      where c.id = p_campaign and in_audience(c.commission_id, c.cell_id, c.duty)) then
    raise exception 'not_allowed';
  end if;
  insert into payments (request_id, campaign_id, member_id, amount, method, reference, unit, recorded_by)
  select p_request, p_campaign, auth.uid(), p_amount, p_method, coalesce(trim(p_reference), ''),
         weekly_amount, auth.uid()
  from money_settings returning * into added;
  perform notify_money(case when p_campaign is null then 'collector' else 'treasurer' end,
    jsonb_build_object('title_fr',
      (select full_name from profiles where id = auth.uid()) || ' · ' || payment_label(added)));
end $$;

-- Espèces reçues (ou envoi Wave constaté) : noté directement par la personne qui encaisse.
create function public.record_payment(p_request uuid, p_member uuid, p_campaign uuid, p_amount int,
                                      p_method text, p_day date default current_date) returns void
language plpgsql security definer set search_path = public as $$
declare added payments;
begin
  if not (case when p_campaign is null then can_collect() else can_treasure() end) then
    raise exception 'not_allowed';
  end if;
  if exists (select 1 from payments where request_id = p_request) then return; end if;
  perform check_payment(p_campaign, p_amount);
  if p_day > current_date or p_day < current_date - 366
     or not exists (select 1 from profiles where id = p_member and status = 'accepted') then
    raise exception 'not_allowed';
  end if;
  insert into payments (request_id, campaign_id, member_id, amount, method, status, unit, paid_on,
                        recorded_by, decided_by)
  select p_request, p_campaign, p_member, p_amount, p_method, 'confirmed', weekly_amount, p_day,
         auth.uid(), auth.uid()
  from money_settings returning * into added;
  insert into journal (actor, action, target) values (auth.uid(), 'record_payment', p_member);
  if p_member <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (p_member, 'payment_confirmed', jsonb_build_object('title_fr', payment_label(added)));
  end if;
end $$;

create function public.decide_payment(p_payment uuid, p_ok boolean, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare found_row payments;
begin
  select * into found_row from payments where id = p_payment for update;
  if found_row.id is null
     or not (case when found_row.campaign_id is null then can_collect() else can_treasure() end) then
    raise exception 'not_allowed';
  end if;
  if found_row.status <> 'pending' then return; end if;
  update payments set status = case when p_ok then 'confirmed' else 'rejected' end,
    decided_by = auth.uid(), note = coalesce(p_note, '') where id = p_payment;
  insert into journal (actor, action, target)
  values (auth.uid(), case when p_ok then 'confirm_payment' else 'reject_payment' end,
          found_row.member_id);
  if found_row.member_id <> auth.uid() then
    insert into notifications (member_id, kind, data)
    values (found_row.member_id,
            case when p_ok then 'payment_confirmed' else 'payment_rejected' end,
            jsonb_build_object('title_fr', payment_label(found_row)));
  end if;
end $$;

-- Erreur de saisie : le paiement reste dans l'historique, marqué annulé.
create function public.cancel_payment(p_payment uuid, p_note text) returns void
language plpgsql security definer set search_path = public as $$
declare found_row payments;
begin
  select * into found_row from payments where id = p_payment for update;
  if found_row.id is null or not is_accepted() or not (
       can_treasure()
       or (found_row.status = 'pending' and found_row.member_id = auth.uid())
       or (found_row.campaign_id is null and has_duty('collector') and found_row.decided_by = auth.uid()))
  then
    raise exception 'not_allowed';
  end if;
  if found_row.status not in ('pending', 'confirmed') then return; end if;
  if found_row.status = 'confirmed' and length(trim(coalesce(p_note, ''))) = 0 then
    raise exception 'note_required';
  end if;
  update payments set status = 'cancelled', decided_by = auth.uid(), note = coalesce(p_note, '')
  where id = p_payment;
  insert into journal (actor, action, target) values (auth.uid(), 'cancel_payment', found_row.member_id);
end $$;

-- ===== Les jeudis payés : 500 F quand le jeudi vaut 100 F couvrent les 5 prochains jeudis =====
create function public.next_thursday(d date) returns date
language sql immutable as $$ select d + ((4 - extract(isodow from d)::int + 7) % 7) $$;

create function public.covered_thursdays(m uuid) returns setof date
language plpgsql stable security definer set search_path = public as $$
declare p record; upcoming date; credit int := 0;
begin
  for p in select amount, unit, paid_on from payments
           where member_id = m and campaign_id is null and status = 'confirmed'
           order by paid_on, created_at loop
    if upcoming is null or upcoming < next_thursday(p.paid_on) then
      upcoming := next_thursday(p.paid_on);
    end if;
    credit := credit + p.amount;
    while credit >= p.unit loop
      return next upcoming;
      upcoming := upcoming + 7;
      credit := credit - p.unit;
    end loop;
  end loop;
end $$;

create function public.my_weekly()
returns table (covered_until date, next_day date, next_covered boolean)
language sql stable security definer set search_path = public as $$
  select max(d), next_thursday(current_date), coalesce(bool_or(d = next_thursday(current_date)), false)
  from covered_thursdays(auth.uid()) d where is_accepted()
$$;

-- La liste du collecteur pour un jeudi : qui est à jour, qui a donné quoi cette semaine-là.
create function public.thursday_list(p_day date)
returns table (member_id uuid, full_name text, covered boolean, covered_until date,
               cash bigint, mobile bigint, pending bigint)
language sql stable security definer set search_path = public as $$
  select p.id, p.full_name, coalesce(c.covered, false), c.until,
         coalesce(w.cash, 0), coalesce(w.mobile, 0), coalesce(w.pending, 0)
  from profiles p
  left join lateral (select bool_or(d = p_day) as covered, max(d) as until
                     from covered_thursdays(p.id) d) c on true
  left join lateral (
    select sum(amount) filter (where status = 'confirmed' and method = 'cash') as cash,
           sum(amount) filter (where status = 'confirmed' and method <> 'cash') as mobile,
           sum(amount) filter (where status = 'pending') as pending
    from payments x where x.member_id = p.id and x.campaign_id is null
      and x.paid_on between p_day - 6 and p_day) w on true
  where p.status = 'accepted' and (public.can_collect() or public.can_audit())
  order by p.full_name
$$;

-- Le rappel des 100 francs n'est pas envoyé à qui a déjà payé ce jeudi.
create function public.skip_covered_reminder() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.kind = 'rule' and new.data ->> 'clip' = 'thursday'
     and next_thursday(split_part(new.dedupe, ':', 3)::date) in
         (select covered_thursdays(new.member_id)) then
    return null;
  end if;
  return new;
end $$;
create trigger notifications_skip_covered before insert on public.notifications
  for each row execute function public.skip_covered_reminder();

-- ===== Dépenses et versements du collecteur au trésorier =====
create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid references public.campaigns (id),
  label text not null check (length(trim(label)) > 1),
  amount int not null check (amount > 0),
  spent_on date not null default current_date,
  recorded_by uuid default auth.uid() references public.profiles (id) on delete set null,
  cancelled boolean not null default false
);
alter table public.expenses enable row level security;
revoke all on public.expenses from anon, authenticated;
grant select, insert on public.expenses to authenticated;
grant update (cancelled) on public.expenses to authenticated;
create policy expenses_read on public.expenses for select to authenticated using (public.can_audit());
create policy expenses_add on public.expenses for insert to authenticated
  with check (public.can_treasure() and recorded_by = auth.uid());
create policy expenses_cancel on public.expenses for update to authenticated
  using (public.can_treasure()) with check (public.can_treasure());

create table public.handovers (
  id uuid primary key default gen_random_uuid(),
  day date not null default current_date,
  amount int not null check (amount > 0),
  collector_id uuid default auth.uid() references public.profiles (id) on delete set null,
  confirmed_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.handovers enable row level security;
revoke all on public.handovers from anon, authenticated;
grant select on public.handovers to authenticated;
grant insert (day, amount) on public.handovers to authenticated;
grant update (confirmed_by) on public.handovers to authenticated;
create policy handovers_read on public.handovers for select to authenticated
  using (public.can_collect() or public.can_audit());
create policy handovers_add on public.handovers for insert to authenticated
  with check (public.can_collect() and collector_id = auth.uid());
create policy handovers_confirm on public.handovers for update to authenticated
  using (public.can_treasure() and confirmed_by is null)
  with check (public.can_treasure() and confirmed_by = auth.uid());

-- ===== Totaux =====
-- Chaque membre voit les totaux des collectes qui le concernent, jamais le détail des autres.
create function public.campaign_summary()
returns table (id uuid, title text, details text, kind text, goal int, amount int, due date,
               beneficiary text, closed boolean, collected bigint, spent bigint,
               my_paid bigint, my_pending bigint, payers bigint, expected bigint)
language sql stable security definer set search_path = public as $$
  select c.id, c.title, c.details, c.kind, c.goal, c.amount, c.due, c.beneficiary, c.closed,
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'confirmed'), 0),
    coalesce((select sum(e.amount) from expenses e
              where e.campaign_id = c.id and not e.cancelled), 0),
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'confirmed' and p.member_id = auth.uid()), 0),
    coalesce((select sum(p.amount) from payments p
              where p.campaign_id = c.id and p.status = 'pending' and p.member_id = auth.uid()), 0),
    (select count(distinct p.member_id) from payments p
     where p.campaign_id = c.id and p.status = 'confirmed'),
    (select count(*) from audience(c.commission_id, c.cell_id, c.duty))
  from campaigns c
  where public.can_audit() or public.in_audience(c.commission_id, c.cell_id, c.duty)
  order by c.closed, c.created_at desc
$$;

create function public.money_totals() returns table (collected bigint, spent bigint)
language sql stable security definer set search_path = public as $$
  select coalesce((select sum(amount) from payments where status = 'confirmed'), 0),
         coalesce((select sum(amount) from expenses where not cancelled), 0)
  where public.can_audit()
$$;

-- ===== Le bureau du dahira, nommé par le super admin =====
create table public.bureau (
  member_id uuid primary key references public.profiles (id) on delete cascade,
  title text not null check (length(trim(title)) > 1),
  rank int not null default 0
);
alter table public.bureau enable row level security;
revoke all on public.bureau from anon, authenticated;
grant select, insert, update, delete on public.bureau to authenticated;
create policy bureau_read on public.bureau for select to authenticated using (public.is_accepted());
create policy bureau_write on public.bureau for all to authenticated
  using (public.is_super_admin()) with check (public.is_super_admin());

-- ===== Droits d'exécution =====
revoke execute on function
  public.can_treasure(), public.can_collect(), public.can_audit(),
  public.in_audience(uuid, uuid, text), public.notify_campaign(), public.notify_money(text, jsonb),
  public.payment_label(public.payments), public.check_payment(uuid, int),
  public.declare_payment(uuid, uuid, int, text, text),
  public.record_payment(uuid, uuid, uuid, int, text, date),
  public.decide_payment(uuid, boolean, text), public.cancel_payment(uuid, text),
  public.next_thursday(date), public.covered_thursdays(uuid), public.my_weekly(),
  public.thursday_list(date), public.skip_covered_reminder(), public.campaign_summary(),
  public.money_totals() from public, anon, authenticated;
grant execute on function
  public.can_treasure(), public.can_collect(), public.can_audit(),
  public.in_audience(uuid, uuid, text),
  public.declare_payment(uuid, uuid, int, text, text),
  public.record_payment(uuid, uuid, uuid, int, text, date),
  public.decide_payment(uuid, boolean, text), public.cancel_payment(uuid, text),
  public.my_weekly(), public.thursday_list(date), public.campaign_summary(),
  public.money_totals() to authenticated;
