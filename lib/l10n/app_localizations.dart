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
  /// **'Première connexion ou mot de passe oublié ?'**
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
  /// **'Le dahira se retrouve chaque semaine. Pour accéder à l\'application, demandez votre adhésion.'**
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
  /// **'Votre rôle se trouve dans Accueil → Cotisations.'**
  String get moneyHelp;

  /// No description provided for @announcements.
  ///
  /// In fr, this message translates to:
  /// **'Annonces'**
  String get announcements;

  /// No description provided for @planning.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get planning;

  /// No description provided for @notifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @noAnnouncements.
  ///
  /// In fr, this message translates to:
  /// **'Aucune annonce.'**
  String get noAnnouncements;

  /// No description provided for @noNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Aucune notification.'**
  String get noNotifications;

  /// No description provided for @newAnnouncement.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle annonce'**
  String get newAnnouncement;

  /// No description provided for @title.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get title;

  /// No description provided for @message.
  ///
  /// In fr, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @optionalIn.
  ///
  /// In fr, this message translates to:
  /// **'Traduction facultative'**
  String get optionalIn;

  /// No description provided for @audience.
  ///
  /// In fr, this message translates to:
  /// **'Pour qui ?'**
  String get audience;

  /// No description provided for @everyone.
  ///
  /// In fr, this message translates to:
  /// **'Tout le dahira'**
  String get everyone;

  /// No description provided for @eventDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'événement (facultative)'**
  String get eventDate;

  /// No description provided for @place.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get place;

  /// No description provided for @publish.
  ///
  /// In fr, this message translates to:
  /// **'Publier'**
  String get publish;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @coming.
  ///
  /// In fr, this message translates to:
  /// **'Je viens'**
  String get coming;

  /// No description provided for @notComing.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get notComing;

  /// No description provided for @comingCount.
  ///
  /// In fr, this message translates to:
  /// **'Présents : {count}'**
  String comingCount(String count);

  /// No description provided for @myTurn.
  ///
  /// In fr, this message translates to:
  /// **'Mon tour'**
  String get myTurn;

  /// No description provided for @atYourHome.
  ///
  /// In fr, this message translates to:
  /// **'Chez vous'**
  String get atYourHome;

  /// No description provided for @iConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Je confirme'**
  String get iConfirm;

  /// No description provided for @confirmed.
  ///
  /// In fr, this message translates to:
  /// **'Confirmé'**
  String get confirmed;

  /// No description provided for @askSwap.
  ///
  /// In fr, this message translates to:
  /// **'Échanger'**
  String get askSwap;

  /// No description provided for @swapAsked.
  ///
  /// In fr, this message translates to:
  /// **'Échange demandé'**
  String get swapAsked;

  /// No description provided for @skipped.
  ///
  /// In fr, this message translates to:
  /// **'Pas de dahira'**
  String get skipped;

  /// No description provided for @skipWeek.
  ///
  /// In fr, this message translates to:
  /// **'Sauter cette semaine'**
  String get skipWeek;

  /// No description provided for @changeHost.
  ///
  /// In fr, this message translates to:
  /// **'Changer d\'hôte'**
  String get changeHost;

  /// No description provided for @generate.
  ///
  /// In fr, this message translates to:
  /// **'Proposer le planning'**
  String get generate;

  /// No description provided for @publishPlanning.
  ///
  /// In fr, this message translates to:
  /// **'Publier le planning'**
  String get publishPlanning;

  /// No description provided for @draft.
  ///
  /// In fr, this message translates to:
  /// **'Brouillon : visible par les organisateurs seulement'**
  String get draft;

  /// No description provided for @noPlanning.
  ///
  /// In fr, this message translates to:
  /// **'Planning pas encore publié.'**
  String get noPlanning;

  /// No description provided for @canHost.
  ///
  /// In fr, this message translates to:
  /// **'Je peux accueillir le dahira'**
  String get canHost;

  /// No description provided for @address.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get address;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré'**
  String get saved;

  /// No description provided for @manageAnnouncements.
  ///
  /// In fr, this message translates to:
  /// **'Publier les annonces'**
  String get manageAnnouncements;

  /// No description provided for @managePlanning.
  ///
  /// In fr, this message translates to:
  /// **'Gérer le planning des dahiras'**
  String get managePlanning;

  /// No description provided for @nHostAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Vous recevez le dahira le {date}.'**
  String nHostAssigned(String date);

  /// No description provided for @nHostReminder.
  ///
  /// In fr, this message translates to:
  /// **'Rappel : le dahira est chez vous le {date}.'**
  String nHostReminder(String date);

  /// No description provided for @nThursday.
  ///
  /// In fr, this message translates to:
  /// **'Demain dahira : n\'oubliez pas vos 100 francs.'**
  String get nThursday;

  /// No description provided for @nEventReminder.
  ///
  /// In fr, this message translates to:
  /// **'Demain : {title}'**
  String nEventReminder(String title);

  /// No description provided for @country.
  ///
  /// In fr, this message translates to:
  /// **'Pays'**
  String get country;

  /// No description provided for @otherCountry.
  ///
  /// In fr, this message translates to:
  /// **'Autre pays'**
  String get otherCountry;

  /// No description provided for @otherCountryHelp.
  ///
  /// In fr, this message translates to:
  /// **'Commencez par + et l\'indicatif'**
  String get otherCountryHelp;

  /// No description provided for @badPhone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro non valide'**
  String get badPhone;

  /// No description provided for @confirmPassword.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPassword;

  /// No description provided for @passwordMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe sont différents.'**
  String get passwordMismatch;

  /// No description provided for @passwordSaved.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe enregistré.'**
  String get passwordSaved;

  /// No description provided for @tooManyAttempts.
  ///
  /// In fr, this message translates to:
  /// **'Trop d’essais. Patientez avant de recommencer.'**
  String get tooManyAttempts;

  /// No description provided for @badCode.
  ///
  /// In fr, this message translates to:
  /// **'Code incorrect ou expiré.'**
  String get badCode;

  /// No description provided for @samePassword.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un mot de passe différent de l’ancien.'**
  String get samePassword;

  /// No description provided for @weakPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe trop faible.'**
  String get weakPassword;

  /// No description provided for @alreadyRegistered.
  ///
  /// In fr, this message translates to:
  /// **'Cet e-mail est déjà inscrit.'**
  String get alreadyRegistered;

  /// No description provided for @updateAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Une nouvelle version est disponible.'**
  String get updateAvailable;

  /// No description provided for @download.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger'**
  String get download;

  /// No description provided for @listen.
  ///
  /// In fr, this message translates to:
  /// **'Écouter'**
  String get listen;

  /// No description provided for @record.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer un message vocal'**
  String get record;

  /// No description provided for @stopRecording.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter et envoyer'**
  String get stopRecording;

  /// No description provided for @reminderVoices.
  ///
  /// In fr, this message translates to:
  /// **'Audios des rappels'**
  String get reminderVoices;

  /// No description provided for @voiceHostAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Vous accueillez le dahira'**
  String get voiceHostAssigned;

  /// No description provided for @voiceHostReminder.
  ///
  /// In fr, this message translates to:
  /// **'Rappel à l’hôte'**
  String get voiceHostReminder;

  /// No description provided for @voiceEvent.
  ///
  /// In fr, this message translates to:
  /// **'Rappel d’un événement'**
  String get voiceEvent;

  /// No description provided for @planningProposed.
  ///
  /// In fr, this message translates to:
  /// **'Planning proposé. Vérifiez-le, puis publiez-le.'**
  String get planningProposed;

  /// No description provided for @noHostAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Rien à proposer : personne n\'a coché « Je peux accueillir », ou il n\'y a plus de jeudi libre cette année.'**
  String get noHostAvailable;

  /// No description provided for @nothingToPublish.
  ///
  /// In fr, this message translates to:
  /// **'Rien à publier : proposez d\'abord le planning.'**
  String get nothingToPublish;

  /// No description provided for @planningPublished.
  ///
  /// In fr, this message translates to:
  /// **'Planning publié'**
  String get planningPublished;

  /// No description provided for @attach.
  ///
  /// In fr, this message translates to:
  /// **'Joindre une image ou un PDF'**
  String get attach;

  /// No description provided for @badFile.
  ///
  /// In fr, this message translates to:
  /// **'Fichier refusé : image ou PDF de 5 Mo au maximum.'**
  String get badFile;

  /// No description provided for @shareWhatsApp.
  ///
  /// In fr, this message translates to:
  /// **'Partager sur WhatsApp'**
  String get shareWhatsApp;

  /// No description provided for @offlineMode.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion : dernières données affichées.'**
  String get offlineMode;

  /// No description provided for @waiting.
  ///
  /// In fr, this message translates to:
  /// **'En attente de connexion : {n} action(s).'**
  String waiting(String n);

  /// No description provided for @syncDone.
  ///
  /// In fr, this message translates to:
  /// **'{n} action(s) envoyée(s).'**
  String syncDone(String n);

  /// No description provided for @syncRefused.
  ///
  /// In fr, this message translates to:
  /// **'{n} action(s) refusée(s) par le serveur.'**
  String syncRefused(String n);

  /// No description provided for @pushChannel.
  ///
  /// In fr, this message translates to:
  /// **'Notifications sur ce téléphone'**
  String get pushChannel;

  /// No description provided for @emailChannel.
  ///
  /// In fr, this message translates to:
  /// **'Notifications par e-mail'**
  String get emailChannel;

  /// No description provided for @blockedMonths.
  ///
  /// In fr, this message translates to:
  /// **'Mois où je ne peux pas accueillir'**
  String get blockedMonths;

  /// No description provided for @wantedCell.
  ///
  /// In fr, this message translates to:
  /// **'Cellule souhaitée'**
  String get wantedCell;

  /// No description provided for @photo.
  ///
  /// In fr, this message translates to:
  /// **'Photo (facultative)'**
  String get photo;

  /// No description provided for @myProfile.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get myProfile;

  /// No description provided for @phoneVisible.
  ///
  /// In fr, this message translates to:
  /// **'Montrer mon numéro aux membres'**
  String get phoneVisible;

  /// No description provided for @textSize.
  ///
  /// In fr, this message translates to:
  /// **'Taille du texte'**
  String get textSize;

  /// No description provided for @about.
  ///
  /// In fr, this message translates to:
  /// **'À propos et confidentialité'**
  String get about;

  /// No description provided for @privacy.
  ///
  /// In fr, this message translates to:
  /// **'Vos informations servent seulement au fonctionnement du dahira. Les administrateurs voient votre fiche, les autres membres votre nom, quartier, photo, et votre numéro seulement si vous le permettez. Vous pouvez les corriger ou supprimer votre compte ici.'**
  String get privacy;

  /// No description provided for @deleteAccount.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon compte'**
  String get deleteAccount;

  /// No description provided for @irreversible.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive.'**
  String get irreversible;

  /// No description provided for @lastSuperAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Nommez d\'abord un autre super admin.'**
  String get lastSuperAdmin;

  /// No description provided for @addMember.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un membre'**
  String get addMember;

  /// No description provided for @emailOptional.
  ///
  /// In fr, this message translates to:
  /// **'E-mail (facultatif)'**
  String get emailOptional;

  /// No description provided for @memberConsent.
  ///
  /// In fr, this message translates to:
  /// **'La personne est d\'accord pour être inscrite'**
  String get memberConsent;

  /// No description provided for @memberAdded.
  ///
  /// In fr, this message translates to:
  /// **'Membre ajouté'**
  String get memberAdded;

  /// No description provided for @giveEmail.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un e-mail'**
  String get giveEmail;

  /// No description provided for @noAccount.
  ///
  /// In fr, this message translates to:
  /// **'sans e-mail'**
  String get noAccount;

  /// No description provided for @deleteMember.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le membre'**
  String get deleteMember;

  /// No description provided for @hostingAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Accueil des dahiras'**
  String get hostingAdmin;

  /// No description provided for @lockHosting.
  ///
  /// In fr, this message translates to:
  /// **'Fixé par le bureau (le membre ne peut pas changer)'**
  String get lockHosting;

  /// No description provided for @lockedInfo.
  ///
  /// In fr, this message translates to:
  /// **'Votre disponibilité est fixée par le bureau.'**
  String get lockedInfo;

  /// No description provided for @pendingApproval.
  ///
  /// In fr, this message translates to:
  /// **'En attente de validation'**
  String get pendingApproval;

  /// No description provided for @approve.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get approve;

  /// No description provided for @annRejected.
  ///
  /// In fr, this message translates to:
  /// **'Annonce refusée'**
  String get annRejected;

  /// No description provided for @annToApprove.
  ///
  /// In fr, this message translates to:
  /// **'Annonce à valider'**
  String get annToApprove;

  /// No description provided for @sentForApproval.
  ///
  /// In fr, this message translates to:
  /// **'Envoyée pour validation'**
  String get sentForApproval;

  /// No description provided for @urgent.
  ///
  /// In fr, this message translates to:
  /// **'Message urgent (arrive même si les notifications sont coupées)'**
  String get urgent;

  /// No description provided for @urgentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Urgent'**
  String get urgentLabel;

  /// No description provided for @repeat.
  ///
  /// In fr, this message translates to:
  /// **'Répétition'**
  String get repeat;

  /// No description provided for @once.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois'**
  String get once;

  /// No description provided for @weekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get weekly;

  /// No description provided for @monthly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois'**
  String get monthly;

  /// No description provided for @reminders.
  ///
  /// In fr, this message translates to:
  /// **'Rappels réguliers'**
  String get reminders;

  /// No description provided for @newReminder.
  ///
  /// In fr, this message translates to:
  /// **'Rappel'**
  String get newReminder;

  /// No description provided for @weekday.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get weekday;

  /// No description provided for @hourLabel.
  ///
  /// In fr, this message translates to:
  /// **'Heure'**
  String get hourLabel;

  /// No description provided for @pause.
  ///
  /// In fr, this message translates to:
  /// **'Suspendre jusqu\'à une date'**
  String get pause;

  /// No description provided for @pausedUntil.
  ///
  /// In fr, this message translates to:
  /// **'Suspendu jusqu\'au'**
  String get pausedUntil;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @skipNoDahira.
  ///
  /// In fr, this message translates to:
  /// **'Pas de rappel la veille d\'une semaine sans dahira'**
  String get skipNoDahira;

  /// No description provided for @tasks.
  ///
  /// In fr, this message translates to:
  /// **'Tâches'**
  String get tasks;

  /// No description provided for @myTasks.
  ///
  /// In fr, this message translates to:
  /// **'Mes tâches'**
  String get myTasks;

  /// No description provided for @allTasks.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les tâches'**
  String get allTasks;

  /// No description provided for @newTask.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle tâche'**
  String get newTask;

  /// No description provided for @noTasks.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tâche'**
  String get noTasks;

  /// No description provided for @details.
  ///
  /// In fr, this message translates to:
  /// **'Détails'**
  String get details;

  /// No description provided for @priority.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get priority;

  /// No description provided for @low.
  ///
  /// In fr, this message translates to:
  /// **'Basse'**
  String get low;

  /// No description provided for @normal.
  ///
  /// In fr, this message translates to:
  /// **'Normale'**
  String get normal;

  /// No description provided for @high.
  ///
  /// In fr, this message translates to:
  /// **'Haute'**
  String get high;

  /// No description provided for @dueDate.
  ///
  /// In fr, this message translates to:
  /// **'Échéance (facultative)'**
  String get dueDate;

  /// No description provided for @late.
  ///
  /// In fr, this message translates to:
  /// **'En retard'**
  String get late;

  /// No description provided for @todo.
  ///
  /// In fr, this message translates to:
  /// **'À faire'**
  String get todo;

  /// No description provided for @doing.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get doing;

  /// No description provided for @done.
  ///
  /// In fr, this message translates to:
  /// **'Terminée'**
  String get done;

  /// No description provided for @validated.
  ///
  /// In fr, this message translates to:
  /// **'Validée'**
  String get validated;

  /// No description provided for @reopen.
  ///
  /// In fr, this message translates to:
  /// **'Rouvrir'**
  String get reopen;

  /// No description provided for @assignTo.
  ///
  /// In fr, this message translates to:
  /// **'Confier à'**
  String get assignTo;

  /// No description provided for @chooseMember.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un membre'**
  String get chooseMember;

  /// No description provided for @categories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get categories;

  /// No description provided for @newCategory.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get newCategory;

  /// No description provided for @manageTasks.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les tâches'**
  String get manageTasks;

  /// No description provided for @nTask.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle tâche'**
  String get nTask;

  /// No description provided for @nTaskDue.
  ///
  /// In fr, this message translates to:
  /// **'Tâche à finir demain'**
  String get nTaskDue;

  /// No description provided for @nTaskDone.
  ///
  /// In fr, this message translates to:
  /// **'Tâche terminée'**
  String get nTaskDone;

  /// No description provided for @nTaskValidated.
  ///
  /// In fr, this message translates to:
  /// **'Tâche validée'**
  String get nTaskValidated;

  /// No description provided for @attendance.
  ///
  /// In fr, this message translates to:
  /// **'Présences du dahira'**
  String get attendance;

  /// No description provided for @present.
  ///
  /// In fr, this message translates to:
  /// **'Présent'**
  String get present;

  /// No description provided for @absent.
  ///
  /// In fr, this message translates to:
  /// **'Absent'**
  String get absent;

  /// No description provided for @recentAbsences.
  ///
  /// In fr, this message translates to:
  /// **'Absences sur les 4 dernières fois'**
  String get recentAbsences;

  /// No description provided for @money.
  ///
  /// In fr, this message translates to:
  /// **'Cotisations'**
  String get money;

  /// No description provided for @weeklyFee.
  ///
  /// In fr, this message translates to:
  /// **'Les 100 francs du dahira'**
  String get weeklyFee;

  /// No description provided for @paidUntil.
  ///
  /// In fr, this message translates to:
  /// **'À jour jusqu\'au {date}'**
  String paidUntil(String date);

  /// No description provided for @notPaid.
  ///
  /// In fr, this message translates to:
  /// **'Le prochain dahira n\'est pas encore payé'**
  String get notPaid;

  /// No description provided for @pay.
  ///
  /// In fr, this message translates to:
  /// **'Payer'**
  String get pay;

  /// No description provided for @amount.
  ///
  /// In fr, this message translates to:
  /// **'Montant (F)'**
  String get amount;

  /// No description provided for @coversWeeks.
  ///
  /// In fr, this message translates to:
  /// **'Couvre {count} dahira(s)'**
  String coversWeeks(String count);

  /// No description provided for @recipient.
  ///
  /// In fr, this message translates to:
  /// **'Destinataire'**
  String get recipient;

  /// No description provided for @openWave.
  ///
  /// In fr, this message translates to:
  /// **'Copier le numéro et ouvrir Wave'**
  String get openWave;

  /// No description provided for @numberCopied.
  ///
  /// In fr, this message translates to:
  /// **'Numéro copié. Dans Wave, choisissez « Envoyer » et collez-le.'**
  String get numberCopied;

  /// No description provided for @openOrange.
  ///
  /// In fr, this message translates to:
  /// **'Orange Money (#144#)'**
  String get openOrange;

  /// No description provided for @iSent.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai envoyé l\'argent'**
  String get iSent;

  /// No description provided for @reference.
  ///
  /// In fr, this message translates to:
  /// **'Référence de la transaction (facultative)'**
  String get reference;

  /// No description provided for @declared.
  ///
  /// In fr, this message translates to:
  /// **'Noté. Il comptera après vérification.'**
  String get declared;

  /// No description provided for @noNumber.
  ///
  /// In fr, this message translates to:
  /// **'Le numéro n\'est pas encore enregistré.'**
  String get noNumber;

  /// No description provided for @campaigns.
  ///
  /// In fr, this message translates to:
  /// **'Collectes'**
  String get campaigns;

  /// No description provided for @newCampaign.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle collecte'**
  String get newCampaign;

  /// No description provided for @sass.
  ///
  /// In fr, this message translates to:
  /// **'Sass'**
  String get sass;

  /// No description provided for @adiya.
  ///
  /// In fr, this message translates to:
  /// **'Adiya'**
  String get adiya;

  /// No description provided for @project.
  ///
  /// In fr, this message translates to:
  /// **'Projet'**
  String get project;

  /// No description provided for @goal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif total (facultatif)'**
  String get goal;

  /// No description provided for @perMember.
  ///
  /// In fr, this message translates to:
  /// **'Montant par membre (facultatif)'**
  String get perMember;

  /// No description provided for @beneficiary.
  ///
  /// In fr, this message translates to:
  /// **'Bénéficiaire (facultatif)'**
  String get beneficiary;

  /// No description provided for @collected.
  ///
  /// In fr, this message translates to:
  /// **'Collecté'**
  String get collected;

  /// No description provided for @spent.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé'**
  String get spent;

  /// No description provided for @myPaid.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai versé'**
  String get myPaid;

  /// No description provided for @remaining.
  ///
  /// In fr, this message translates to:
  /// **'Reste à verser'**
  String get remaining;

  /// No description provided for @closeCampaign.
  ///
  /// In fr, this message translates to:
  /// **'Clôturer'**
  String get closeCampaign;

  /// No description provided for @closedCampaign.
  ///
  /// In fr, this message translates to:
  /// **'Clôturée'**
  String get closedCampaign;

  /// No description provided for @myPayments.
  ///
  /// In fr, this message translates to:
  /// **'Mes paiements'**
  String get myPayments;

  /// No description provided for @toCheck.
  ///
  /// In fr, this message translates to:
  /// **'À vérifier'**
  String get toCheck;

  /// No description provided for @refused.
  ///
  /// In fr, this message translates to:
  /// **'Refusé'**
  String get refused;

  /// No description provided for @cancelled.
  ///
  /// In fr, this message translates to:
  /// **'Annulé'**
  String get cancelled;

  /// No description provided for @cash.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get cash;

  /// No description provided for @mobile.
  ///
  /// In fr, this message translates to:
  /// **'Wave / Orange Money'**
  String get mobile;

  /// No description provided for @cashDesk.
  ///
  /// In fr, this message translates to:
  /// **'Caisse'**
  String get cashDesk;

  /// No description provided for @thursdayTab.
  ///
  /// In fr, this message translates to:
  /// **'Dahira'**
  String get thursdayTab;

  /// No description provided for @covered.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get covered;

  /// No description provided for @recordCash.
  ///
  /// In fr, this message translates to:
  /// **'Noter les espèces'**
  String get recordCash;

  /// No description provided for @recordPayment.
  ///
  /// In fr, this message translates to:
  /// **'Noter un paiement'**
  String get recordPayment;

  /// No description provided for @cancelPayment.
  ///
  /// In fr, this message translates to:
  /// **'Annuler ce paiement'**
  String get cancelPayment;

  /// No description provided for @handover.
  ///
  /// In fr, this message translates to:
  /// **'Remettre au trésorier'**
  String get handover;

  /// No description provided for @handovers.
  ///
  /// In fr, this message translates to:
  /// **'Versements au trésorier'**
  String get handovers;

  /// No description provided for @received.
  ///
  /// In fr, this message translates to:
  /// **'J\'ai reçu'**
  String get received;

  /// No description provided for @expenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get expenses;

  /// No description provided for @newExpense.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle dépense'**
  String get newExpense;

  /// No description provided for @expenseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé'**
  String get expenseLabel;

  /// No description provided for @balance.
  ///
  /// In fr, this message translates to:
  /// **'Solde de la caisse'**
  String get balance;

  /// No description provided for @moneySettings.
  ///
  /// In fr, this message translates to:
  /// **'Numéros et montant'**
  String get moneySettings;

  /// No description provided for @weeklyAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant par dahira (F)'**
  String get weeklyAmount;

  /// No description provided for @collectorName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du collecteur'**
  String get collectorName;

  /// No description provided for @collectorWave.
  ///
  /// In fr, this message translates to:
  /// **'Numéro Wave du collecteur'**
  String get collectorWave;

  /// No description provided for @treasurerName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du trésorier'**
  String get treasurerName;

  /// No description provided for @treasurerWave.
  ///
  /// In fr, this message translates to:
  /// **'Numéro Wave du trésorier'**
  String get treasurerWave;

  /// No description provided for @treasurerOm.
  ///
  /// In fr, this message translates to:
  /// **'Numéro Orange Money du trésorier (facultatif)'**
  String get treasurerOm;

  /// No description provided for @sharePayment.
  ///
  /// In fr, this message translates to:
  /// **'Partager'**
  String get sharePayment;

  /// No description provided for @bureau.
  ///
  /// In fr, this message translates to:
  /// **'Le bureau'**
  String get bureau;

  /// No description provided for @addToBureau.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter au bureau'**
  String get addToBureau;

  /// No description provided for @position.
  ///
  /// In fr, this message translates to:
  /// **'Fonction (Président, Secrétaire…)'**
  String get position;

  /// No description provided for @nPaymentDeclared.
  ///
  /// In fr, this message translates to:
  /// **'Paiement à vérifier'**
  String get nPaymentDeclared;

  /// No description provided for @nPaymentConfirmed.
  ///
  /// In fr, this message translates to:
  /// **'Paiement confirmé'**
  String get nPaymentConfirmed;

  /// No description provided for @nPaymentRejected.
  ///
  /// In fr, this message translates to:
  /// **'Paiement refusé'**
  String get nPaymentRejected;

  /// No description provided for @nCampaign.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle collecte'**
  String get nCampaign;

  /// No description provided for @excused.
  ///
  /// In fr, this message translates to:
  /// **'Empêchement'**
  String get excused;

  /// No description provided for @markedBy.
  ///
  /// In fr, this message translates to:
  /// **'Noté par {name}'**
  String markedBy(String name);

  /// No description provided for @takers.
  ///
  /// In fr, this message translates to:
  /// **'Qui prend les présences'**
  String get takers;

  /// No description provided for @gender.
  ///
  /// In fr, this message translates to:
  /// **'Sexe'**
  String get gender;

  /// No description provided for @male.
  ///
  /// In fr, this message translates to:
  /// **'Homme'**
  String get male;

  /// No description provided for @female.
  ///
  /// In fr, this message translates to:
  /// **'Femme'**
  String get female;

  /// No description provided for @bothGenders.
  ///
  /// In fr, this message translates to:
  /// **'Hommes et femmes'**
  String get bothGenders;

  /// No description provided for @collectors.
  ///
  /// In fr, this message translates to:
  /// **'Collecteurs'**
  String get collectors;

  /// No description provided for @addCollector.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un collecteur'**
  String get addCollector;

  /// No description provided for @sentWaiting.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé, en attente de confirmation'**
  String get sentWaiting;

  /// No description provided for @purpose.
  ///
  /// In fr, this message translates to:
  /// **'Pour quoi ?'**
  String get purpose;

  /// No description provided for @event.
  ///
  /// In fr, this message translates to:
  /// **'Évènement'**
  String get event;

  /// No description provided for @social.
  ///
  /// In fr, this message translates to:
  /// **'Demande sociale'**
  String get social;

  /// No description provided for @dahiraDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour du dahira'**
  String get dahiraDay;

  /// No description provided for @handoverFor.
  ///
  /// In fr, this message translates to:
  /// **'Versement pour'**
  String get handoverFor;

  /// No description provided for @weeklyCollection.
  ///
  /// In fr, this message translates to:
  /// **'Collecte du dahira'**
  String get weeklyCollection;

  /// No description provided for @percentReached.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % atteint'**
  String percentReached(String percent);

  /// No description provided for @preview.
  ///
  /// In fr, this message translates to:
  /// **'Aperçu'**
  String get preview;

  /// No description provided for @editDraft.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get editDraft;

  /// No description provided for @stopDraft.
  ///
  /// In fr, this message translates to:
  /// **'Terminer l’enregistrement'**
  String get stopDraft;

  /// No description provided for @kindEvent.
  ///
  /// In fr, this message translates to:
  /// **'Événement'**
  String get kindEvent;

  /// No description provided for @kindChant.
  ///
  /// In fr, this message translates to:
  /// **'Chant'**
  String get kindChant;

  /// No description provided for @kindVideo.
  ///
  /// In fr, this message translates to:
  /// **'Vidéo'**
  String get kindVideo;

  /// No description provided for @kindDua.
  ///
  /// In fr, this message translates to:
  /// **'Prière'**
  String get kindDua;

  /// No description provided for @kindConference.
  ///
  /// In fr, this message translates to:
  /// **'Conférence'**
  String get kindConference;

  /// No description provided for @channels.
  ///
  /// In fr, this message translates to:
  /// **'Chaînes'**
  String get channels;

  /// No description provided for @publications.
  ///
  /// In fr, this message translates to:
  /// **'Publications'**
  String get publications;

  /// No description provided for @addPost.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une publication'**
  String get addPost;

  /// No description provided for @addChannel.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une chaîne'**
  String get addChannel;

  /// No description provided for @titleAndLink.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un titre ; le lien doit commencer par https://'**
  String get titleAndLink;

  /// No description provided for @visibleToAll.
  ///
  /// In fr, this message translates to:
  /// **'Visible aussi par les visiteurs'**
  String get visibleToAll;

  /// No description provided for @postHint.
  ///
  /// In fr, this message translates to:
  /// **'Écrivez une légende ou collez un lien'**
  String get postHint;

  /// No description provided for @addFile.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une image, vidéo, audio ou PDF'**
  String get addFile;

  /// No description provided for @fileTooBig.
  ///
  /// In fr, this message translates to:
  /// **'Fichier trop lourd ({size} Mo). Maximum : 25 Mo.'**
  String fileTooBig(int size);

  /// No description provided for @videoTooLong.
  ///
  /// In fr, this message translates to:
  /// **'La vidéo dépasse une minute.'**
  String get videoTooLong;

  /// No description provided for @unsupportedFile.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier ne peut pas être lu.'**
  String get unsupportedFile;

  /// No description provided for @invalidLink.
  ///
  /// In fr, this message translates to:
  /// **'Ce lien n\'est pas valide.'**
  String get invalidLink;

  /// No description provided for @swapNext.
  ///
  /// In fr, this message translates to:
  /// **'Échanger avec le suivant'**
  String get swapNext;

  /// No description provided for @chooseTreasurer.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le trésorier parmi les membres'**
  String get chooseTreasurer;

  /// No description provided for @myDates.
  ///
  /// In fr, this message translates to:
  /// **'Mes dates d’accueil'**
  String get myDates;

  /// No description provided for @clearAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout effacer'**
  String get clearAll;

  /// No description provided for @removeFromPhone.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer de mon téléphone'**
  String get removeFromPhone;

  /// No description provided for @cancelSwap.
  ///
  /// In fr, this message translates to:
  /// **'Annuler ma demande'**
  String get cancelSwap;

  /// No description provided for @refuseSwap.
  ///
  /// In fr, this message translates to:
  /// **'Refuser l\'échange'**
  String get refuseSwap;

  /// No description provided for @nSwapRequest.
  ///
  /// In fr, this message translates to:
  /// **'{name} demande un échange pour le {date}.'**
  String nSwapRequest(String name, String date);

  /// No description provided for @nSwapRefused.
  ///
  /// In fr, this message translates to:
  /// **'Échange refusé : vous gardez le {date}.'**
  String nSwapRefused(String date);

  /// No description provided for @nSwapDone.
  ///
  /// In fr, this message translates to:
  /// **'Échange fait : vous n\'accueillez plus le {date}.'**
  String nSwapDone(String date);

  /// No description provided for @sharePost.
  ///
  /// In fr, this message translates to:
  /// **'Partager une photo ou un fichier'**
  String get sharePost;

  /// No description provided for @caption.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une légende…'**
  String get caption;

  /// No description provided for @visibleDays.
  ///
  /// In fr, this message translates to:
  /// **'Visible : {days} jour(s)'**
  String visibleDays(String days);

  /// No description provided for @emojis.
  ///
  /// In fr, this message translates to:
  /// **'Émojis'**
  String get emojis;

  /// No description provided for @writeText.
  ///
  /// In fr, this message translates to:
  /// **'Écrire un texte'**
  String get writeText;

  /// No description provided for @changeFile.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un autre fichier'**
  String get changeFile;

  /// No description provided for @editPost.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la publication'**
  String get editPost;

  /// No description provided for @takePicture.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get takePicture;

  /// No description provided for @photosVideos.
  ///
  /// In fr, this message translates to:
  /// **'Photos et vidéos'**
  String get photosVideos;

  /// No description provided for @documentAudio.
  ///
  /// In fr, this message translates to:
  /// **'Document ou audio'**
  String get documentAudio;

  /// No description provided for @linkTitle.
  ///
  /// In fr, this message translates to:
  /// **'Titre (ex. : Canal Telegram Kourel 1)'**
  String get linkTitle;

  /// No description provided for @checkConnection.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez votre connexion, puis réessayez.'**
  String get checkConnection;

  /// No description provided for @upcomingPrograms.
  ///
  /// In fr, this message translates to:
  /// **'Programmes à venir'**
  String get upcomingPrograms;

  /// No description provided for @annualPrograms.
  ///
  /// In fr, this message translates to:
  /// **'Programmes annuels'**
  String get annualPrograms;

  /// No description provided for @addProgram.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un programme'**
  String get addProgram;

  /// No description provided for @programPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Période de l\'année'**
  String get programPeriod;

  /// No description provided for @programDate.
  ///
  /// In fr, this message translates to:
  /// **'Date (si connue)'**
  String get programDate;

  /// No description provided for @dateUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Date à confirmer'**
  String get dateUnknown;

  /// No description provided for @removeDate.
  ///
  /// In fr, this message translates to:
  /// **'Retirer la date'**
  String get removeDate;

  /// No description provided for @amountByCategory.
  ///
  /// In fr, this message translates to:
  /// **'Montant par catégorie'**
  String get amountByCategory;

  /// No description provided for @program.
  ///
  /// In fr, this message translates to:
  /// **'Programme annuel'**
  String get program;

  /// No description provided for @mySass.
  ///
  /// In fr, this message translates to:
  /// **'Mes sass à collecter'**
  String get mySass;

  /// No description provided for @sendNotice.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer une notification'**
  String get sendNotice;

  /// No description provided for @onlyUnpaid.
  ///
  /// In fr, this message translates to:
  /// **'Seulement ceux qui n\'ont pas fini de payer'**
  String get onlyUnpaid;

  /// No description provided for @handToTreasurer.
  ///
  /// In fr, this message translates to:
  /// **'Remettre au trésorier'**
  String get handToTreasurer;

  /// No description provided for @noticeSent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyé à {count} personne(s)'**
  String noticeSent(int count);

  /// No description provided for @noCollector.
  ///
  /// In fr, this message translates to:
  /// **'Sans collecteur (trésorier)'**
  String get noCollector;

  /// No description provided for @solicit.
  ///
  /// In fr, this message translates to:
  /// **'Solliciter des diayanté'**
  String get solicit;

  /// No description provided for @eachMember.
  ///
  /// In fr, this message translates to:
  /// **'Montant par membre'**
  String get eachMember;

  /// No description provided for @totalGoal.
  ///
  /// In fr, this message translates to:
  /// **'Objectif total'**
  String get totalGoal;

  /// No description provided for @myShare.
  ///
  /// In fr, this message translates to:
  /// **'Ma part'**
  String get myShare;

  /// No description provided for @myObligations.
  ///
  /// In fr, this message translates to:
  /// **'Mes obligations'**
  String get myObligations;

  /// No description provided for @readAloud.
  ///
  /// In fr, this message translates to:
  /// **'Lire à voix haute'**
  String get readAloud;

  /// No description provided for @editProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le profil'**
  String get editProfile;

  /// No description provided for @previous.
  ///
  /// In fr, this message translates to:
  /// **'Précédent'**
  String get previous;

  /// No description provided for @nextProposal.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get nextProposal;

  /// No description provided for @proposal.
  ///
  /// In fr, this message translates to:
  /// **'Proposition'**
  String get proposal;

  /// No description provided for @postpone.
  ///
  /// In fr, this message translates to:
  /// **'Reporter ce dahira'**
  String get postpone;

  /// No description provided for @cancelDahira.
  ///
  /// In fr, this message translates to:
  /// **'Annuler ce dahira'**
  String get cancelDahira;

  /// No description provided for @exportPdf.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en PDF'**
  String get exportPdf;

  /// No description provided for @aboutDahira.
  ///
  /// In fr, this message translates to:
  /// **'Le dahira'**
  String get aboutDahira;

  /// No description provided for @qadrChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir le 1er jour du Ramadan'**
  String get qadrChoose;

  /// No description provided for @qadrNight.
  ///
  /// In fr, this message translates to:
  /// **'Nuit du jeudi {d} au vendredi {f} ({n}e nuit)'**
  String qadrNight(String d, String f, String n);

  /// No description provided for @captionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Légende'**
  String get captionLabel;

  /// No description provided for @captionHint.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une légende (deux appuis)'**
  String get captionHint;

  /// No description provided for @moveUp.
  ///
  /// In fr, this message translates to:
  /// **'Monter'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In fr, this message translates to:
  /// **'Descendre'**
  String get moveDown;

  /// No description provided for @seeDues.
  ///
  /// In fr, this message translates to:
  /// **'Voir mes sass et assignations'**
  String get seeDues;

  /// No description provided for @unlockMoney.
  ///
  /// In fr, this message translates to:
  /// **'Déverrouillez pour voir l’argent'**
  String get unlockMoney;

  /// No description provided for @nNewPost.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle publication'**
  String get nNewPost;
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
