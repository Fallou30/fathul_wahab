# Fathoul Wahab — فتح الوهاب (phase 1)

Adhésion validée par un administrateur, connexion par e-mail, rôles, commissions,
français / arabe / wolof, thème clair ou sombre.

**État : la base de données est testée ; l'application Flutter n'a pas encore été compilée.**
La première compilation se fait à l'étape 3.

## 1. Supabase (gratuit)
1. Créer un projet sur supabase.com (région Europe).
2. SQL Editor : coller tout `supabase/migrations/0001_phase1.sql`, puis Run.
3. Authentication > Sign In / Providers > Email : désactiver « Confirm email »
   (l'adhésion est validée par un administrateur).
4. Authentication > Emails > « Reset password » : ajouter `{{ .Token }}` dans le message,
   pour que le membre reçoive un code à saisir dans l'application.
5. Noter l'URL du projet et la clé publique « anon » (ou « publishable »).
   Ne jamais utiliser la clé `service_role` / `secret` dans l'application.

Le service d'e-mail intégré de Supabase est très limité : configurer Brevo (SMTP)
avant d'inviter les membres.

## 2. GitHub
Créer un dépôt, puis dans Git Bash, depuis ce dossier :

    git init -b main
    git add .
    git commit -m "Phase 1 : comptes, roles, commissions, langues"
    git remote add origin https://github.com/VOTRE_COMPTE/fathoul-wahab.git
    git push -u origin main

Dans le dépôt : Settings > Secrets and variables > Actions > onglet **Variables** :
`SUPABASE_URL` et `SUPABASE_ANON_KEY`.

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
