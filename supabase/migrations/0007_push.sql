-- Téléphones à prévenir. À exécuter après 0006, une seule fois.
create table public.device_tokens (
  token text primary key,
  member_id uuid not null references public.profiles (id) on delete cascade,
  lang text not null default 'fr'
);
-- Aucune politique : seuls la fonction ci-dessous et le serveur y accèdent.
alter table public.device_tokens enable row level security;

create function public.register_device(device_token text, device_lang text) returns void
language sql security definer set search_path = public as $$
  insert into device_tokens (token, member_id, lang)
  select device_token, auth.uid(), device_lang where auth.uid() is not null
  on conflict (token) do update set member_id = excluded.member_id, lang = excluded.lang
$$;
