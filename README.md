# Fathoul Wahab — فتح الوهاب

Application du dahira (Android et web/iPhone), en français, arabe et wolof.
Flutter, Supabase, Firebase Cloud Messaging.

## 1. État du projet

✅ fait · 🧪 codé, à tester · ⬜ à faire

### Phase 1 : comptes et organisation
- ✅ Adhésion validée par un administrateur, connexion par e-mail
- ✅ Rôles, commissions, cellules, annuaire, langues, thème
- 🧪 Mot de passe choisi après acceptation, oublié, ou à changer
- 🧪 Photo et cellule souhaitée à l'adhésion
- 🧪 Inscription d'un membre par le bureau (avec ou sans e-mail), suppression d'un compte
- 🧪 Profil, numéro visible ou non, taille du texte, « À propos »
- 🧪 Verrouillage par empreinte des écrans d'argent (Android)
- 🧪 Notification d'une nouvelle publication (`0035`) des écrans d'argent

### Phase 2 : annonces, planning, rappels, audio
- ✅ Annonces, « je viens / je ne viens pas », planning d'accueil, échanges
- ✅ Notifications dans l'appli
- 🧪 Validation des annonces, messages urgents, événements répétés
- 🧪 Rappels réguliers réglables (jour, heure, destinataires, suspension)
- 🧪 Disponibilité d'accueil fixée par le bureau, mois impossibles
- 🧪 Audios wolof, image ou PDF, partage WhatsApp
- 🧪 Notifications push, e-mails (désactivés tant que le membre ne les active pas)
- 🧪 Annonces par cellule ou par rôle, mode hors connexion

### Phase 3 : organisation
- 🧪 Catégories de membres configurables
- 🧪 Tâches (membre, cellule, commission, catégorie), priorité, échéance, validation, rappel la veille
- 🧪 Présences du jeudi par cellule, suivi des absences

### Phase 4 : cotisations et collecte
- 🧪 100 francs du jeudi : envoi par Wave au collecteur puis « J'ai envoyé », ou espèces notées par le collecteur
- 🧪 Avance : 500 F couvrent les 5 prochains jeudis ; pas de rappel pour qui a déjà payé
- 🧪 Collectes (sass, adiya, projet) avec objectif, montant par membre, échéance et destinataires
- 🧪 Caisse : vérification des envois, versements du collecteur, dépenses, solde, annulation avec motif
- 🧪 Le bureau du dahira (membres et fonctions), nommé par le super admin
- 🧪 Export PDF de la caisse (trésorier, commissaire aux comptes, super admin)
- ⬜ Verrouillage par empreinte

### Ajustements après essais
- 🧪 Jour du dahira réglable ; présences et « Payer » proposés ce jour-là seulement
- 🧪 Personnes désignées pour les présences, mise à jour en direct, « empêchement »
- 🧪 Plusieurs collecteurs choisis parmi les membres, numéro modifiable
- 🧪 Sexe des membres ; sass (montant) ou adiya (libre) pour un projet, un évènement ou du social
- 🧪 Versement rattaché à une collecte, confirmé par le trésorier seul
- 🧪 Accueil allégé, rôles dans les réglages, photo agrandie au toucher
- 🧪 Images, fichiers et audios consultables hors connexion ; aperçu et audio avant de publier
- 🧪 Nouvel accueil (annonces importantes, activité récente)
- 🧪 Publications (texte, image, vidéo, audio, PDF, lien) avec durée et modification ; canaux du dahira
- 🧪 Lecture des images, PDF et vidéos dans l'application ; télécharger ou retirer du téléphone
- ⬜ Pages du dahira

### Tour d'accueil, trésorier et échanges (`0015` à `0017`)
- 🧪 Chacun n'est prévenu que de sa prochaine date, au plus 2 mois avant ; page « Mes dates d'accueil »
- 🧪 Échange : demande, « Échanger avec le suivant » ou refus par les organisateurs
- 🧪 Trésorier choisi parmi les membres, numéros modifiables
- 🧪 Tout effacer dans les notifications ; audio avec pause, reprise et progression

### Publications (`0018`, `0019`)
- 🧪 Durée d'affichage (1 jour par défaut), titres des liens et noms des chaînes modifiables

### Hors connexion et liens (`0020`)
- 🧪 Photos, pièces jointes, audios et publications (sauf vidéos) gardés d'avance, sans rechargement
- 🧪 Actions faites sans réseau mises en attente (icône avec leur nombre), envoyées au retour du réseau
- 🧪 Liens affichés avec image, titre, description et adresse (YouTube, Telegram, Facebook, autres sites),
  avec le logo du réseau quand la page n'a pas d'image

### Programmes annuels (`0021`)
- 🧪 Thiant du 20e jour du Ramadan, Laylatoul Qadr, Gamou ; autres programmes ajoutables
- 🧪 Sans date : en bas de l'accueil ; date connue : en haut, avec image (logo du dahira par défaut) ;
  une fois la date passée, retour en bas
- 🧪 Modifier une publication : aperçu du fichier actuel et remplacement
- 🧪 Lecteur audio placé sous le texte, sans l'écraser

### Collectes détaillées (`0022` à `0027`)
- 🧪 Collecteur proposé selon le sexe ; collecteurs de sass par catégorie, qui ne voient et ne confirment que les leurs
- 🧪 Collecte liée à un programme annuel ; sass : montant par membre de chaque catégorie, objectif calculé et affiché
- 🧪 Adiya avec diayanté (avec ou sans montant) ; obligations et collectes qui me concernent
- 🧪 Saisie des montants, message vocal d'une collecte, lecture à voix haute, notifications ciblées

### Accueil et planning (`0028` à `0030`)
- 🧪 Tout membre peut accueillir sauf indisponibilité ; 8 prochaines semaines attribuées et publiées seules
- 🧪 Profil : un admin des membres corrige les informations d'un membre
- 🧪 Plusieurs propositions de planning à comparer avant publication
- 🧪 Reporter (l'hôte, les présences et le paiement suivent) ou annuler un dahira (les hôtes sont décalés)
- 🧪 Export PDF du planning ; notifications de plus de 90 jours effacées ; planning d'une année terminée effaçable
- 🧪 Annonces (avec leurs audios et fichiers) et publications périmées effacées après un an (`0031`) ;
  publications sans date de fin, paiements et collectes conservés

### Hors connexion : règle
- 🧪 Pas d'écran d'erreur faute de réseau ; les données gardées restent, sinon l'écran attend en silence
- 🧪 Annonces, publications et réponses en attente visibles avec une horloge, envoyées au retour du réseau
- ⬜ Horloge sur les autres actions (paiements, tâches, présences) ; connexion et mot de passe exigent le réseau

### Page « Le dahira » (`0033`)
- 🧪 Présentation et albums (photos, vidéos, audios avec légende), modifiables par les admins
- 🧪 Laylatoul Qadr : tableau de Cheikh Ahmadou Bamba et calcul de la nuit, sans réseau
- 🧪 Sections déplaçables, médias en haut ou en bas, légendes par double appui (`0034`)
- ⬜ Traductions arabe et wolof du texte

### Phases suivantes (⬜)
5. Discussions et sondages
6. Pilote puis version 1.0
7. Appels audio et vidéo
8. Paiement automatique (Wave, Orange Money)

## 2. Par acteur

| Acteur | Disponible | À faire |
| --- | --- | --- |
| Visiteur | Présentation, demande d'adhésion avec photo et cellule | |
| Membre | Profil, annuaire, annonces, planning, tâches, notifications, audios, cotisations, suppression du compte | Discussions |
| Responsable de cellule | Voit ses membres, annonces, tâches et présences de sa cellule | |
| Dieuwrigne et adjoints de commission | Gèrent les membres, annonces, tâches | Discussion |
| Commission organisation (responsables) | Planning, disponibilité d'accueil | |
| Dieuwrigne du dahira | Consulte les fiches, publie, valide, rappels, audios | Suivi |
| Trésorier | Collectes, vérification, versements reçus, dépenses, solde | Export |
| Collecteur du jeudi | Liste du jeudi, espèces, envois Wave, versement au trésorier | |
| Commissaire aux comptes | Consulte la caisse, sans rien modifier | Export |
| Administrateur | Selon ses droits : adhésions et inscriptions, annonces et validation, planning | Nouveaux modules |
| Super admin | Tous les droits, nomme les rôles et le bureau, règle les numéros Wave | Nouveaux modules |

## 3. Installation

### Supabase
1. SQL Editor : exécuter dans l'ordre, une seule fois, les fichiers `supabase/migrations/0001` à `0031`.
   Après une mise à jour du projet, exécuter seulement les nouveaux fichiers, **avant** d'installer la nouvelle version.
2. Puis `supabase/cron.sql`, `supabase/voix_storage.sql` et `supabase/pieces_storage.sql`,
   `supabase/photos_storage.sql` et `supabase/publications_storage.sql`.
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

### Inscription de membres par le bureau
    npx supabase functions deploy members --project-ref fyjiqvidsqrpmadstxgs --no-verify-jwt
La fonction vérifie elle-même que l'appelant a le droit de gérer les membres. Un membre inscrit
avec un e-mail se connecte avec « mot de passe oublié » ; sans e-mail, il n'a pas de connexion
tant qu'un administrateur n'en ajoute pas un.

### Aperçu des liens
    npx supabase functions deploy preview --project-ref fyjiqvidsqrpmadstxgs --no-verify-jwt
Sert à la version web (iPhone), où le navigateur ne peut pas lire les autres sites. La fonction
vérifie que l'appelant est un membre accepté. Sur Android, le téléphone lit la
page lui-même. Certains sites, surtout Facebook, refusent l'aperçu : le lien s'affiche quand même.

### Hors connexion
- Une vidéo n'est gardée que si on la « Télécharge ». Une page YouTube, Telegram ou Facebook
  demande toujours le réseau ; seul son aperçu reste visible.
- Se connecter, inscrire ou supprimer un membre, proposer le planning : réseau obligatoire.
- Sur le web, un gros fichier ne peut pas attendre le réseau : l'application demande de vérifier
  la connexion.

### Tâches et présences
- Confier une tâche : administrateur avec le droit « tâches » ou dieuwrigne du dahira (à tous),
  responsable de commission ou de cellule (aux siens). La personne qui l'a donnée valide.
- Présences : le responsable pour sa cellule ; dieuwrigne et administrateurs des membres pour tous.
- Catégories : administrateurs des membres (onglet Commissions).

### Cotisations et collecte
L'application ne manipule pas d'argent : l'envoi se fait dans Wave (ou Orange Money), ou de la main
à la main, et l'application note qui a donné quoi.
1. Membres : attribuer les rôles « Trésorier », « Collecteur » et « Commissaire aux comptes ».
2. Super admin : Cotisations > Caisse > réglages (icône en haut) : jour du dahira, montant, nom et
   numéro Wave du trésorier. Caisse > Collecteurs : choisir les membres et leur numéro.
   Les numéros sont saisis dans l'application, **jamais écrits dans le code** (ce dépôt est public).
- « Payer » pour le dahira apparaît le jour du dahira et disparaît après l'envoi signalé ou les
  espèces notées. Wave ne prévient pas l'application : le collecteur confirme chaque envoi.
- Un versement au trésorier n'est confirmé que par une personne ayant le rôle « Trésorier »
  (un super admin doit se le donner).
3. Le numéro du trésorier doit être réservé au dahira, distinct de ses dépenses personnelles.
4. Un envoi déclaré par un membre ne compte qu'après vérification sur le compte Wave.
- « Copier le numéro et ouvrir Wave » ouvre Wave sur Android ; le numéro et le montant sont à saisir
  dans Wave. Sur iPhone, ouvrir Wave soi-même.
- Aucun paiement n'est supprimé : il est refusé ou annulé avec un motif.
- Chaque membre voit ses paiements et les totaux des collectes, pas ce que les autres ont donné.
- Le bureau se compose dans l'onglet Commissions.

### E-mails de notification
La fonction `push` envoie aussi un e-mail pour les annonces, les tours d'accueil et les événements
(pas pour le rappel du jeudi). Désactivés par défaut : chaque membre les active dans les réglages.
1. Brevo > SMTP & API > **API Keys** : créer une clé (différente de la clé SMTP).
2. Supabase > Edge Functions > Secrets : `BREVO_API_KEY` et `EMAIL_FROM` (expéditeur vérifié dans Brevo).
3. Redéployer la fonction (commande ci-dessus, étape 4).

**Limite gratuite : 300 e-mails par jour**, partagés avec les codes « mot de passe oublié ».
Chaque membre qui les active en consomme un par annonce. Au-delà, les e-mails ne partent plus ce jour-là.

### Règles des annonces et du planning
- Tout le dahira ou un rôle : administrateurs des annonces et dieuwrigne du dahira.
- Programmes annuels : ceux qui peuvent publier les ajoutent, les datent et les suppriment.
- Commission : ses dieuwrigne et adjoints. Cellule : son responsable. Leurs annonces attendent
  la validation du dieuwrigne du dahira ou d'un administrateur des annonces.
- Un message urgent arrive même si le membre a coupé ses notifications.
- Le bureau (droit planning, responsables de l'organisation) peut fixer la disponibilité d'un
  membre : Membres > menu > Accueil des dahiras.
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
