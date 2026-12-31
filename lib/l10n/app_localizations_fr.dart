// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get signIn => 'Se connecter';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get requestMembership => 'Demander mon adhésion';

  @override
  String get haveAccount => 'J\'ai déjà un compte';

  @override
  String get fullName => 'Prénom et nom';

  @override
  String get phone => 'Téléphone';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get neighbourhood => 'Quartier';

  @override
  String get consent => 'J\'accepte que le dahira conserve ces informations.';

  @override
  String get send => 'Envoyer ma demande';

  @override
  String get required => 'Champ obligatoire';

  @override
  String get badEmail => 'E-mail non valide';

  @override
  String get shortPassword => '8 caractères au minimum';

  @override
  String get consentNeeded => 'Votre accord est nécessaire.';

  @override
  String get error =>
      'Une erreur est survenue. Vérifiez la connexion et réessayez.';

  @override
  String get badCredentials => 'E-mail ou mot de passe incorrect.';

  @override
  String get forgot => 'Mot de passe oublié ?';

  @override
  String get sendCode => 'Recevoir un code par e-mail';

  @override
  String get code => 'Code reçu par e-mail';

  @override
  String get changePassword => 'Changer le mot de passe';

  @override
  String get pendingTitle => 'Demande en attente';

  @override
  String get pendingText => 'Un administrateur doit accepter votre demande.';

  @override
  String get rejectedTitle => 'Demande refusée';

  @override
  String get suspendedTitle => 'Compte suspendu';

  @override
  String get refresh => 'Actualiser';

  @override
  String get greeting => 'As-salaamu aleykum';

  @override
  String get home => 'Accueil';

  @override
  String get members => 'Membres';

  @override
  String get commissions => 'Commissions';

  @override
  String get settings => 'Réglages';

  @override
  String get requests => 'Demandes d\'adhésion';

  @override
  String get noRequests => 'Aucune demande en attente.';

  @override
  String get accept => 'Accepter';

  @override
  String get reject => 'Refuser';

  @override
  String get suspend => 'Suspendre';

  @override
  String get reactivate => 'Réactiver';

  @override
  String get reason => 'Motif';

  @override
  String get cancel => 'Annuler';

  @override
  String get confirm => 'Valider';

  @override
  String get search => 'Rechercher';

  @override
  String get myCommissions => 'Mes commissions';

  @override
  String get none => 'Aucune';

  @override
  String get head => 'Dieuwrigne';

  @override
  String get deputy => 'Adjoint';

  @override
  String get member => 'Membre';

  @override
  String get add => 'Ajouter';

  @override
  String get remove => 'Retirer';

  @override
  String get newCommission => 'Nouvelle commission';

  @override
  String get name => 'Nom';

  @override
  String get adminRights => 'Droits d\'administration';

  @override
  String get adminTitle => 'Titre';

  @override
  String get manageMembers => 'Gérer les adhésions et les membres';

  @override
  String get manageCommissions => 'Gérer les commissions';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Celui du téléphone';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get welcomeText =>
      'Le dahira se retrouve chaque jeudi. Pour accéder à l\'application, demandez votre adhésion.';

  @override
  String get cell => 'Cellule';

  @override
  String get cells => 'Cellules';

  @override
  String get newCell => 'Nouvelle cellule';

  @override
  String get noLeader => 'Sans responsable';

  @override
  String get chooseLeader => 'Choisir le responsable';

  @override
  String get myRoles => 'Mes rôles';

  @override
  String get superAdmin => 'Super administrateur';

  @override
  String get administrator => 'Administrateur';

  @override
  String get dieuwrigne => 'Dieuwrigne du dahira';

  @override
  String get treasurer => 'Trésorier';

  @override
  String get collector => 'Collecteur';

  @override
  String get auditor => 'Commissaire aux comptes';

  @override
  String get cellLeader => 'Responsable de cellule';

  @override
  String get adminHelp =>
      'Vous gérez les adhésions ou les commissions selon vos droits.';

  @override
  String get dieuwrigneHelp =>
      'Vous consultez toutes les fiches des membres. Les annonces arrivent en phase 2.';

  @override
  String get moneyHelp =>
      'Ce rôle est enregistré. La gestion des cotisations arrive en phase 4.';
}
