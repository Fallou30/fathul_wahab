-- Titre d'un lien publié et nom d'une chaîne modifiables. À exécuter après 0018, une seule fois.
grant update (title) on public.posts to authenticated;
revoke update on public.channels from anon, authenticated;
grant update (name, url) on public.channels to authenticated;
