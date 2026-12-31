import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_wo.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
    Locale('wo')
  ];

  /// No description provided for @signIn.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get signOut;

  /// No description provided for @requestMembership.
  ///
  /// In fr, this message translates to:
  /// **'Demander mon adhésion'**
  String get requestMembership;

  /// No description provided for @haveAccount.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai déjà un compte'**
  String get haveAccount;

  /// No description provided for @fullName.
  ///
  /// In fr, this message translates to:
  /// **'Prénom et nom'**
  String get fullName;

  /// No description provided for @phone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get phone;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @password.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get password;

  /// No description provided for @newPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPassword;

  /// No description provided for @neighbourhood.
  ///
  /// In fr, this message translates to:
  /// **'Quartier'**
  String get neighbourhood;

  /// No description provided for @consent.
  ///
  /// In fr, this message translates to:
  /// **'J\'accepte que le dahira conserve ces informations.'**
  String get consent;

  /// No description provided for @send.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer ma demande'**
  String get send;

  /// No description provided for @required.
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire'**
  String get required;

  /// No description provided for @badEmail.
  ///
  /// In fr, this message translates to:
  /// **'E-mail non valide'**
  String get badEmail;

  /// No description provided for @shortPassword.
  ///
  /// In fr, this message translates to:
  /// **'8 caractères au minimum'**
  String get shortPassword;

  /// No description provided for @consentNeeded.
  ///
  /// In fr, this message translates to:
  /// **'Votre accord est nécessaire.'**
  String get consentNeeded;

  /// No description provided for @error.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue. Vérifiez la connexion et réessayez.'**
  String get error;

  /// No description provided for @badCredentials.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou mot de passe incorrect.'**
  String get badCredentials;

  /// No description provided for @forgot.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgot;

  /// No description provided for @sendCode.
  ///
  /// In fr, this message translates to:
  /// **'Recevoir un code par e-mail'**
  String get sendCode;

  /// No description provided for @code.
  ///
  /// In fr, this message translates to:
  /// **'Code reçu par e-mail'**
  String get code;

  /// No description provided for @changePassword.
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get changePassword;

  /// No description provided for @pendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande en attente'**
  String get pendingTitle;

  /// No description provided for @pendingText.
  ///
  /// In fr, this message translates to:
  /// **'Un administrateur doit accepter votre demande.'**
  String get pendingText;

  /// No description provided for @rejectedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée'**
  String get rejectedTitle;

  /// No description provided for @suspendedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte suspendu'**
  String get suspendedTitle;

  /// No description provided for @refresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get refresh;

  /// No description provided for @greeting.
  ///
  /// In fr, this message translates to:
  /// **'As-salaamu aleykum'**
  String get greeting;

  /// No description provided for @home.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get home;

  /// No description provided for @members.
  ///
  /// In fr, this message translates to:
  /// **'Membres'**
  String get members;

  /// No description provided for @commissions.
  ///
  /// In fr, this message translates to:
  /// **'Commissions'**
  String get commissions;

  /// No description provided for @settings.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settings;

  /// No description provided for @requests.
  ///
  /// In fr, this message translates to:
  /// **'Demandes d\'adhésion'**
  String get requests;

  /// No description provided for @noRequests.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande en attente.'**
  String get noRequests;

  /// No description provided for @accept.
  ///
  /// In fr, this message translates to:
  /// **'Accepter'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In fr, this message translates to:
  /// **'Refuser'**
  String get reject;

  /// No description provided for @suspend.
  ///
  /// In fr, this message translates to:
  /// **'Suspendre'**
  String get suspend;

  /// No description provided for @reactivate.
  ///
  /// In fr, this message translates to:
  /// **'Réactiver'**
  String get reactivate;

  /// No description provided for @reason.
  ///
  /// In fr, this message translates to:
  /// **'Motif'**
  String get reason;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get confirm;

  /// No description provided for @search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get search;

  /// No description provided for @myCommissions.
  ///
  /// In fr, this message translates to:
  /// **'Mes commissions'**
  String get myCommissions;

  /// No description provided for @none.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get none;

  /// No description provided for @head.
  ///
  /// In fr, this message translates to:
  /// **'Dieuwrigne'**
  String get head;

  /// No description provided for @deputy.
  ///
  /// In fr, this message translates to:
  /// **'Adjoint'**
  String get deputy;

  /// No description provided for @member.
  ///
  /// In fr, this message translates to:
  /// **'Membre'**
  String get member;

  /// No description provided for @add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get add;

  /// No description provided for @remove.
  ///
  /// In fr, this message translates to:
  /// **'Retirer'**
  String get remove;

  /// No description provided for @newCommission.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle commission'**
  String get newCommission;

  /// No description provided for @name.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get name;

  /// No description provided for @adminRights.
  ///
  /// In fr, this message translates to:
  /// **'Droits d\'administration'**
  String get adminRights;

  /// No description provided for @adminTitle.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get adminTitle;

  /// No description provided for @manageMembers.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les adhésions et les membres'**
  String get manageMembers;

  /// No description provided for @manageCommissions.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les commissions'**
  String get manageCommissions;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In fr, this message translates to:
  /// **'Celui du téléphone'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get themeDark;

  /// No description provided for @welcomeText.
  ///
  /// In fr, this message translates to:
  /// **'Le dahira se retrouve chaque jeudi. Pour accéder à l\'application, demandez votre adhésion.'**
  String get welcomeText;

  /// No description provided for @cell.
  ///
  /// In fr, this message translates to:
  /// **'Cellule'**
  String get cell;

  /// No description provided for @cells.
  ///
  /// In fr, this message translates to:
  /// **'Cellules'**
  String get cells;

  /// No description provided for @newCell.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle cellule'**
  String get newCell;

  /// No description provided for @noLeader.
  ///
  /// In fr, this message translates to:
  /// **'Sans responsable'**
  String get noLeader;

  /// No description provided for @chooseLeader.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le responsable'**
  String get chooseLeader;

  /// No description provided for @myRoles.
  ///
  /// In fr, this message translates to:
  /// **'Mes rôles'**
  String get myRoles;

  /// No description provided for @superAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Super administrateur'**
  String get superAdmin;

  /// No description provided for @administrator.
  ///
  /// In fr, this message translates to:
  /// **'Administrateur'**
  String get administrator;

  /// No description provided for @dieuwrigne.
  ///
  /// In fr, this message translates to:
  /// **'Dieuwrigne du dahira'**
  String get dieuwrigne;

  /// No description provided for @treasurer.
  ///
  /// In fr, this message translates to:
  /// **'Trésorier'**
  String get treasurer;

  /// No description provided for @collector.
  ///
  /// In fr, this message translates to:
  /// **'Collecteur'**
  String get collector;

  /// No description provided for @auditor.
  ///
  /// In fr, this message translates to:
  /// **'Commissaire aux comptes'**
  String get auditor;

  /// No description provided for @cellLeader.
  ///
  /// In fr, this message translates to:
  /// **'Responsable de cellule'**
  String get cellLeader;

  /// No description provided for @adminHelp.
  ///
  /// In fr, this message translates to:
  /// **'Vous gérez les adhésions ou les commissions selon vos droits.'**
  String get adminHelp;

  /// No description provided for @dieuwrigneHelp.
  ///
  /// In fr, this message translates to:
  /// **'Vous consultez toutes les fiches des membres. Les annonces arrivent en phase 2.'**
  String get dieuwrigneHelp;

  /// No description provided for @moneyHelp.
  ///
  /// In fr, this message translates to:
  /// **'Ce rôle est enregistré. La gestion des cotisations arrive en phase 4.'**
  String get moneyHelp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr', 'wo'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
    case 'wo':
      return AppLocalizationsWo();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
