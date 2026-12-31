# Fathoul Wahab — فتح الوهاب

Application du dahira (Android et web/iPhone), en français, arabe et wolof.
Flutter, Supabase, Firebase Cloud Messaging.

## 1. État du projet

✅ fait · 🧪 codé, à tester · ⬜ à faire

### Phase 1 : comptes et organisation
- ✅ Adhésion validée par un administrateur, connexion par e-mail
- ✅ Rôles, commissions, cellules, annuaire, langues, thème
- 🧪 Mot de passe choisi après acceptation, oublié, ou à changer
- ⬜ Photo et cellule souhaitée à l'adhésion
- ⬜ Inscrire un membre sans compte, supprimer son compte
- ⬜ Taille du texte, visibilité du téléphone

### Phase 2 : annonces, planning, rappels, audio
- ✅ Annonces, « je viens / je ne viens pas », planning d'accueil, échanges
- ✅ Notifications dans l'appli, rappels à 9 h
- 🧪 Audios wolof (rappels, écrans, annonces)
- 🧪 Image ou PDF dans une annonce, partage WhatsApp
- 🧪 Notifications push (Android et web)
- 🧪 Mode hors connexion avec file d'attente
- 🧪 E-mails de notification, choix des canaux (téléphone, e-mail)
- 🧪 Annonces par cellule ou par rôle
- 🧪 Mois impossibles pour accueillir
- ⬜ Validation des annonces
- ⬜ Événements récurrents, rappels réglables

### Phases suivantes (⬜)
3. Catégories et tâches, présences par cellule
4. Cotisations et collecte
5. Discussions et sondages
6. Pilote puis version 1.0
7. Appels audio et vidéo
8. Paiement automatique (Wave, Orange Money)

## 2. Par acteur

| Acteur | Disponible | À faire |
| --- | --- | --- |
| Visiteur | Présentation, demande d'adhésion | Photo, cellule souhaitée |
| Membre | Annuaire, commissions, annonces, planning, notifications, e-mails, audios | Tâches, cotisations, discussions |
| Responsable de cellule | Voit ses membres et leurs téléphones, publie pour sa cellule | Présences, tâches |
| Dieuwrigne et adjoints de commission | Gèrent les membres ; publient pour la commission | Tâches, discussion |
| Dieuwrigne du dahira | Consulte les fiches, publie, enregistre les audios | Validation des annonces, suivi |
| Trésorier | Rôle attribué | Paiements, campagnes, dépenses |
| Collecteur | Rôle attribué | Collecte du jeudi |
| Commissaire aux comptes | Rôle attribué | Lecture des finances |
| Administrateur | Adhésions, cellules, commissions, annonces, planning selon ses droits | Selon les nouveaux modules |
| Super admin | Tous les droits, nomme les rôles | Selon les nouveaux modules |

## 3. Installation

### Supabase
1. SQL Editor : exécuter dans l'ordre, une seule fois, les fichiers `supabase/migrations/0001` à `0008`.
   Après une mise à jour du projet, exécuter seulement les nouveaux fichiers, **avant** d'installer la nouvelle version.
2. Puis `supabase/cron.sql`, `supabase/voix_storage.sql` et `supabase/pieces_storage.sql`.
3. Authentication > Providers > Email : désactiver « Confirm email ».
4. JWT : « Access token expiry » = `604800` (usage hors connexion).
5. E-mails : SMTP personnalisé (Brevo : `smtp-relay.brevo.com`, port `587`, login et clé SMTP,
   expéditeur vérifié). Modèle « Reset password » : le corps doit contenir `{{ .Token }}`.

### Notifications push
1. Configurer Firebase :

       flutterfire configure --project=fathoulwahab --platforms=android,web --android-package-name=sn.fathoulwahab.fathoul_wahab

2. Clé publique « Web Push » dans `lib/ui/push.dart`.
3. Edge Functions > Secrets : `FCM_SERVICE_ACCOUNT` (JSON du compte de service), `WEBHOOK_SECRET`.
4. `npx supabase functions deploy push --project-ref fyjiqvidsqrpmadstxgs --no-verify-jwt`
5. SQL Editor : créer le déclencheur qui appelle la fonction (ne pas enregistrer le secret dans Git) :

       create extension if not exists pg_net;
       create or replace function public.push_notification() returns trigger
       language plpgsql security definer as $$
       begin
         perform net.http_post(
           url := 'https://fyjiqvidsqrpmadstxgs.supabase.co/functions/v1/push',
           headers := jsonb_build_object('Content-Type', 'application/json',
                                         'x-webhook-secret', 'VOTRE_WEBHOOK_SECRET'),
           body := jsonb_build_object('record', to_jsonb(new)));
         return new;
       end $$;
       create trigger push_notification after insert on public.notifications
         for each row execute function public.push_notification();

### E-mails de notification
La fonction `push` envoie aussi un e-mail pour les annonces, les tours d'accueil et les événements
(pas pour le rappel du jeudi). Chaque membre peut le désactiver dans les réglages.
1. Brevo > SMTP & API > **API Keys** : créer une clé (différente de la clé SMTP).
2. Supabase > Edge Functions > Secrets : `BREVO_API_KEY` et `EMAIL_FROM` (expéditeur vérifié dans Brevo).
3. Redéployer la fonction (commande ci-dessus, étape 4).

**Limite gratuite : 300 e-mails par jour**, partagés avec les codes « mot de passe oublié ».
Une annonce à 100 membres en consomme 100. Au-delà, les e-mails ne partent plus ce jour-là.

### Règles des annonces et du planning
- Tout le dahira ou un rôle : administrateurs des annonces et dieuwrigne du dahira.
- Commission : ses dieuwrigne et adjoints. Cellule : son responsable.
- La proposition de planning évite les mois cochés par chaque membre. « Semaine sans dahira »
  et le changement manuel d'hôte n'en tiennent pas compte : vérifier avant de publier.

## 4. Développement et publication
- Lancer : `env.json` (copie de `env.example.json`), puis `bash tool/run_local.sh`.
- Les règles de la base sont testées par `supabase/tests/`, à chaque envoi sur GitHub.
- GitHub > Variables : `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
- GitHub > Secrets : `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`.
  Garder `dahira.jks` et son mot de passe en deux lieux sûrs : sans eux, plus de mise à jour.
- GitHub > Settings > Pages > Source : GitHub Actions.
- Pousser sur `main` met le site à jour. Un tag `vX.Y.Z` publie l'APK.
- Ne jamais commiter `env.json`, `dahira.jks`, la clé de service ni la clé SMTP.

### Liens
- Android : https://github.com/Fallou30/fathul_wahab/releases/latest
- iPhone : https://fallou30.github.io/fathul_wahab/ (Safari > Partager > « Sur l'écran d'accueil »)

## 5. Premier super administrateur

    update profiles set is_super_admin = true, status = 'accepted'
    where email = 'votre@email';