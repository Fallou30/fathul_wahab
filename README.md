# Fathoul Wahab — فتح الوهاب (phases 1 et 2, version 0.3.0)

Adhésion validée par un administrateur, connexion par e-mail, rôles, commissions,
français / arabe / wolof, thème clair ou sombre.

Acteurs : visiteur, membre, responsable de cellule, dieuwrigne et adjoints de commission,
dieuwrigne du dahira, trésorier, collecteur, commissaire aux comptes, administrateur, super admin.

## 1. Supabase (gratuit)
1. Créer un projet sur supabase.com (région Europe).
2. SQL Editor : coller tout `supabase/migrations/0001_phase1.sql`, puis Run.
   Ensuite, dans une nouvelle requête, `0002_roles_cellules.sql`, puis Run.
3. Authentication > Sign In / Providers > Email : désactiver « Confirm email »
   (l'adhésion est validée par un administrateur).
4. Pour « mot de passe oublié », suivre la section « E-mails avec Brevo » ci-dessous.
5. Noter l'URL du projet et la clé publique « anon » (ou « publishable »).
   Ne jamais utiliser la clé `service_role` / `secret` dans l'application.

### E-mails avec Brevo (nécessaire pour modifier le modèle)
1. Créer un compte gratuit sur brevo.com et vérifier une adresse d'expéditeur (Senders).
2. Brevo > SMTP & API > onglet SMTP : noter le « Login » et générer une clé SMTP.
3. Supabase > Authentication > Emails > SMTP Settings : activer « Enable custom SMTP ».
   Host `smtp-relay.brevo.com`, port `587`, Username = le Login, Password = la clé SMTP,
   Sender email = l'adresse vérifiée, Sender name = Fathoul Wahab.
4. Templates > Reset password, onglet Source, remplacer le corps puis enregistrer :

        <h2>Fathoul Wahab</h2>
        <p>Votre code pour changer le mot de passe :</p>
        <p style="font-size:28px"><strong>{{ .Token }}</strong></p>

La clé SMTP ne va que dans Supabase, jamais dans le code.

## 2. GitHub
Créer un dépôt, puis dans Git Bash, depuis ce dossier :

    git init -b main
    git add .
    git commit -m "Phase 1 : comptes, roles, commissions, langues"
    git remote add origin https://github.com/VOTRE_COMPTE/fathoul-wahab.git
    git push -u origin main

Dans le dépôt : Settings > Secrets and variables > Actions > onglet **Variables** :
`SUPABASE_URL` et `SUPABASE_ANON_KEY`.

## Phase 2 : base de données
Dans le SQL Editor, exécuter `supabase/migrations/0003_annonces_planning.sql`, puis
`supabase/cron.sql` (rappels chaque matin à 9 h).

Qui accueille : chaque membre coche « Je peux accueillir » dans Réglages. La commission
Organisation (ou un admin ayant ce droit) propose le planning, l'ajuste, puis le publie.

## Version web (iPhone)
1. GitHub > Settings > Pages > Source : **GitHub Actions** (une seule fois).
2. Pousser sur `main` : la version web est construite et mise en ligne sur
   https://fallou30.github.io/fathul_wahab/
3. Sur iPhone : ouvrir ce lien dans Safari, Partager > « Sur l'écran d'accueil ».

## Lancer en local (Windows, Git Bash)
Il faut Flutter et Android Studio (SDK Android) installés ; `flutter doctor` doit être vert.
Copier `env.example.json` en `env.json` (déjà rempli dans l'archive), brancher un
téléphone Android en mode développeur, puis :

    bash tool/run_local.sh        # lancer
    bash tool/run_local.sh apk    # construire l'APK

## 3. Obtenir l'APK
Onglet Actions > « APK Android » > Run workflow. À la fin, télécharger
`fathoul-wahab-apk`. En cas d'échec, copier le message d'erreur en rouge.

## 4. Premier super administrateur
S'inscrire dans l'application, puis dans le SQL Editor :

    update profiles set is_super_admin = true, status = 'accepted'
    where email = 'votre@email';

Toucher « Actualiser » dans l'application.

## 5. Avant de distribuer : la clé de signature
    keytool -genkeypair -v -keystore dahira.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dahira
    base64 -w0 dahira.jks

Ajouter dans les **Secrets** GitHub : `KEYSTORE_BASE64` (le texte obtenu) et
`KEYSTORE_PASSWORD`. Conserver `dahira.jks` et le mot de passe en deux lieux sûrs :
sans eux, plus de mise à jour possible. Un tag `v1.0.0` publie ensuite l'APK dans Releases
(lien public seulement si le dépôt est public).

## Ce que chaque acteur a aujourd'hui (phases 1 et 2)

| Acteur | Disponible | Reste à faire |
| --- | --- | --- |
| Visiteur | Présentation, demande d'adhésion sans mot de passe | — |
| Membre | Connexion, mot de passe, annuaire, commissions, langue et thème, annonces avec « je viens / je ne viens pas », planning et « mon tour », échange, notifications, écoute des audios | Notifications push, tâches, cotisations, discussions |
| Responsable de cellule | Voit les membres de sa cellule et leur téléphone | Annonces à la cellule, présences, tâches |
| Dieuwrigne et adjoints de commission | Gèrent les membres de leur commission ; le dieuwrigne de commission publie pour elle | Tâches, discussion |
| Dieuwrigne du dahira | Consulte les fiches, publie, enregistre les audios des rappels | Validation des annonces, suivi des activités |
| Trésorier, collecteur, commissaire aux comptes | Rôle attribué seulement | Cotisations et collecte (phase 4) |
| Administrateur | Selon ses droits : adhésions, cellules, commissions, annonces, planning, audios | — |
| Super admin | Tous les droits, nomme les administrateurs et les rôles | — |

Phase 2, encore ouvert : notifications push (application fermée) et e-mail, annonce avec image ou fichier.
Audio : exécuter `0005_voix.sql` puis `supabase/voix_storage.sql` dans Supabase.
