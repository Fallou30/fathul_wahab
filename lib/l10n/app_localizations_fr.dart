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
  String get forgot => 'Première connexion ou mot de passe oublié ?';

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
      'Le dahira se retrouve chaque semaine. Pour accéder à l\'application, demandez votre adhésion.';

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
  String get moneyHelp => 'Votre rôle se trouve dans Accueil → Cotisations.';

  @override
  String get announcements => 'Annonces';

  @override
  String get planning => 'Planning';

  @override
  String get notifications => 'Notifications';

  @override
  String get noAnnouncements => 'Aucune annonce.';

  @override
  String get noNotifications => 'Aucune notification.';

  @override
  String get newAnnouncement => 'Nouvelle annonce';

  @override
  String get title => 'Titre';

  @override
  String get message => 'Message';

  @override
  String get optionalIn => 'Traduction facultative';

  @override
  String get audience => 'Pour qui ?';

  @override
  String get everyone => 'Tout le dahira';

  @override
  String get eventDate => 'Date de l\'événement (facultative)';

  @override
  String get place => 'Lieu';

  @override
  String get publish => 'Publier';

  @override
  String get delete => 'Supprimer';

  @override
  String get coming => 'Je viens';

  @override
  String get notComing => 'Absent';

  @override
  String comingCount(String count) {
    return 'Présents : $count';
  }

  @override
  String get myTurn => 'Mon tour';

  @override
  String get atYourHome => 'Chez vous';

  @override
  String get iConfirm => 'Je confirme';

  @override
  String get confirmed => 'Confirmé';

  @override
  String get askSwap => 'Échanger';

  @override
  String get swapAsked => 'Échange demandé';

  @override
  String get skipped => 'Pas de dahira';

  @override
  String get skipWeek => 'Sauter cette semaine';

  @override
  String get changeHost => 'Changer d\'hôte';

  @override
  String get generate => 'Proposer le planning';

  @override
  String get publishPlanning => 'Publier le planning';

  @override
  String get draft => 'Brouillon : visible par les organisateurs seulement';

  @override
  String get noPlanning => 'Planning pas encore publié.';

  @override
  String get canHost => 'Je peux accueillir le dahira';

  @override
  String get address => 'Adresse';

  @override
  String get save => 'Enregistrer';

  @override
  String get saved => 'Enregistré';

  @override
  String get manageAnnouncements => 'Publier les annonces';

  @override
  String get managePlanning => 'Gérer le planning des dahiras';

  @override
  String nHostAssigned(String date) {
    return 'Vous recevez le dahira le $date.';
  }

  @override
  String nHostReminder(String date) {
    return 'Rappel : le dahira est chez vous le $date.';
  }

  @override
  String get nThursday => 'Demain dahira : n\'oubliez pas vos 100 francs.';

  @override
  String nEventReminder(String title) {
    return 'Demain : $title';
  }

  @override
  String get country => 'Pays';

  @override
  String get otherCountry => 'Autre pays';

  @override
  String get otherCountryHelp => 'Commencez par + et l\'indicatif';

  @override
  String get badPhone => 'Numéro non valide';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get passwordMismatch => 'Les mots de passe sont différents.';

  @override
  String get passwordSaved => 'Mot de passe enregistré.';

  @override
  String get tooManyAttempts =>
      'Trop d’essais. Patientez avant de recommencer.';

  @override
  String get badCode => 'Code incorrect ou expiré.';

  @override
  String get samePassword =>
      'Choisissez un mot de passe différent de l’ancien.';

  @override
  String get weakPassword => 'Mot de passe trop faible.';

  @override
  String get alreadyRegistered => 'Cet e-mail est déjà inscrit.';

  @override
  String get updateAvailable => 'Une nouvelle version est disponible.';

  @override
  String get download => 'Télécharger';

  @override
  String get listen => 'Écouter';

  @override
  String get record => 'Enregistrer un message vocal';

  @override
  String get stopRecording => 'Arrêter et envoyer';

  @override
  String get reminderVoices => 'Audios des rappels';

  @override
  String get voiceHostAssigned => 'Vous accueillez le dahira';

  @override
  String get voiceHostReminder => 'Rappel à l’hôte';

  @override
  String get voiceEvent => 'Rappel d’un événement';

  @override
  String get planningProposed =>
      'Planning proposé. Vérifiez-le, puis publiez-le.';

  @override
  String get noHostAvailable =>
      'Rien à proposer : personne n\'a coché « Je peux accueillir », ou il n\'y a plus de jeudi libre cette année.';

  @override
  String get nothingToPublish =>
      'Rien à publier : proposez d\'abord le planning.';

  @override
  String get planningPublished => 'Planning publié';

  @override
  String get attach => 'Joindre une image ou un PDF';

  @override
  String get badFile => 'Fichier refusé : image ou PDF de 5 Mo au maximum.';

  @override
  String get shareWhatsApp => 'Partager sur WhatsApp';

  @override
  String get offlineMode => 'Hors connexion : dernières données affichées.';

  @override
  String waiting(String n) {
    return 'En attente de connexion : $n action(s).';
  }

  @override
  String syncDone(String n) {
    return '$n action(s) envoyée(s).';
  }

  @override
  String syncRefused(String n) {
    return '$n action(s) refusée(s) par le serveur.';
  }

  @override
  String get pushChannel => 'Notifications sur ce téléphone';

  @override
  String get emailChannel => 'Notifications par e-mail';

  @override
  String get blockedMonths => 'Mois où je ne peux pas accueillir';

  @override
  String get wantedCell => 'Cellule souhaitée';

  @override
  String get photo => 'Photo (facultative)';

  @override
  String get myProfile => 'Mon profil';

  @override
  String get phoneVisible => 'Montrer mon numéro aux membres';

  @override
  String get textSize => 'Taille du texte';

  @override
  String get about => 'À propos et confidentialité';

  @override
  String get privacy =>
      'Vos informations servent seulement au fonctionnement du dahira. Les administrateurs voient votre fiche, les autres membres votre nom, quartier, photo, et votre numéro seulement si vous le permettez. Vous pouvez les corriger ou supprimer votre compte ici.';

  @override
  String get deleteAccount => 'Supprimer mon compte';

  @override
  String get irreversible => 'Cette action est définitive.';

  @override
  String get lastSuperAdmin => 'Nommez d\'abord un autre super admin.';

  @override
  String get addMember => 'Ajouter un membre';

  @override
  String get emailOptional => 'E-mail (facultatif)';

  @override
  String get memberConsent => 'La personne est d\'accord pour être inscrite';

  @override
  String get memberAdded => 'Membre ajouté';

  @override
  String get giveEmail => 'Ajouter un e-mail';

  @override
  String get noAccount => 'sans e-mail';

  @override
  String get deleteMember => 'Supprimer le membre';

  @override
  String get hostingAdmin => 'Accueil des dahiras';

  @override
  String get lockHosting =>
      'Fixé par le bureau (le membre ne peut pas changer)';

  @override
  String get lockedInfo => 'Votre disponibilité est fixée par le bureau.';

  @override
  String get pendingApproval => 'En attente de validation';

  @override
  String get approve => 'Valider';

  @override
  String get annRejected => 'Annonce refusée';

  @override
  String get annToApprove => 'Annonce à valider';

  @override
  String get sentForApproval => 'Envoyée pour validation';

  @override
  String get urgent =>
      'Message urgent (arrive même si les notifications sont coupées)';

  @override
  String get urgentLabel => 'Urgent';

  @override
  String get repeat => 'Répétition';

  @override
  String get once => 'Une seule fois';

  @override
  String get weekly => 'Chaque semaine';

  @override
  String get monthly => 'Chaque mois';

  @override
  String get reminders => 'Rappels réguliers';

  @override
  String get newReminder => 'Rappel';

  @override
  String get weekday => 'Jour';

  @override
  String get hourLabel => 'Heure';

  @override
  String get pause => 'Suspendre jusqu\'à une date';

  @override
  String get pausedUntil => 'Suspendu jusqu\'au';

  @override
  String get edit => 'Modifier';

  @override
  String get skipNoDahira =>
      'Pas de rappel la veille d\'une semaine sans dahira';

  @override
  String get tasks => 'Tâches';

  @override
  String get myTasks => 'Mes tâches';

  @override
  String get allTasks => 'Toutes les tâches';

  @override
  String get newTask => 'Nouvelle tâche';

  @override
  String get noTasks => 'Aucune tâche';

  @override
  String get details => 'Détails';

  @override
  String get priority => 'Priorité';

  @override
  String get low => 'Basse';

  @override
  String get normal => 'Normale';

  @override
  String get high => 'Haute';

  @override
  String get dueDate => 'Échéance (facultative)';

  @override
  String get late => 'En retard';

  @override
  String get todo => 'À faire';

  @override
  String get doing => 'En cours';

  @override
  String get done => 'Terminée';

  @override
  String get validated => 'Validée';

  @override
  String get reopen => 'Rouvrir';

  @override
  String get assignTo => 'Confier à';

  @override
  String get chooseMember => 'Choisir un membre';

  @override
  String get categories => 'Catégories';

  @override
  String get newCategory => 'Nouvelle catégorie';

  @override
  String get manageTasks => 'Gérer les tâches';

  @override
  String get nTask => 'Nouvelle tâche';

  @override
  String get nTaskDue => 'Tâche à finir demain';

  @override
  String get nTaskDone => 'Tâche terminée';

  @override
  String get nTaskValidated => 'Tâche validée';

  @override
  String get attendance => 'Présences du dahira';

  @override
  String get present => 'Présent';

  @override
  String get absent => 'Absent';

  @override
  String get recentAbsences => 'Absences sur les 4 dernières fois';

  @override
  String get money => 'Cotisations';

  @override
  String get weeklyFee => 'Les 100 francs du dahira';

  @override
  String paidUntil(String date) {
    return 'À jour jusqu\'au $date';
  }

  @override
  String get notPaid => 'Le prochain dahira n\'est pas encore payé';

  @override
  String get pay => 'Payer';

  @override
  String get amount => 'Montant (F)';

  @override
  String coversWeeks(String count) {
    return 'Couvre $count dahira(s)';
  }

  @override
  String get recipient => 'Destinataire';

  @override
  String get openWave => 'Copier le numéro et ouvrir Wave';

  @override
  String get numberCopied =>
      'Numéro copié. Dans Wave, choisissez « Envoyer » et collez-le.';

  @override
  String get openOrange => 'Orange Money (#144#)';

  @override
  String get iSent => 'J\'ai envoyé l\'argent';

  @override
  String get reference => 'Référence de la transaction (facultative)';

  @override
  String get declared => 'Noté. Il comptera après vérification.';

  @override
  String get noNumber => 'Le numéro n\'est pas encore enregistré.';

  @override
  String get campaigns => 'Collectes';

  @override
  String get newCampaign => 'Nouvelle collecte';

  @override
  String get sass => 'Sass';

  @override
  String get adiya => 'Adiya';

  @override
  String get project => 'Projet';

  @override
  String get goal => 'Objectif total (facultatif)';

  @override
  String get perMember => 'Montant par membre (facultatif)';

  @override
  String get beneficiary => 'Bénéficiaire (facultatif)';

  @override
  String get collected => 'Collecté';

  @override
  String get spent => 'Dépensé';

  @override
  String get myPaid => 'J\'ai versé';

  @override
  String get remaining => 'Reste à verser';

  @override
  String get closeCampaign => 'Clôturer';

  @override
  String get closedCampaign => 'Clôturée';

  @override
  String get myPayments => 'Mes paiements';

  @override
  String get toCheck => 'À vérifier';

  @override
  String get refused => 'Refusé';

  @override
  String get cancelled => 'Annulé';

  @override
  String get cash => 'Espèces';

  @override
  String get mobile => 'Wave / Orange Money';

  @override
  String get cashDesk => 'Caisse';

  @override
  String get thursdayTab => 'Dahira';

  @override
  String get covered => 'À jour';

  @override
  String get recordCash => 'Noter les espèces';

  @override
  String get recordPayment => 'Noter un paiement';

  @override
  String get cancelPayment => 'Annuler ce paiement';

  @override
  String get handover => 'Remettre au trésorier';

  @override
  String get handovers => 'Versements au trésorier';

  @override
  String get received => 'J\'ai reçu';

  @override
  String get expenses => 'Dépenses';

  @override
  String get newExpense => 'Nouvelle dépense';

  @override
  String get expenseLabel => 'Libellé';

  @override
  String get balance => 'Solde de la caisse';

  @override
  String get moneySettings => 'Numéros et montant';

  @override
  String get weeklyAmount => 'Montant par dahira (F)';

  @override
  String get collectorName => 'Nom du collecteur';

  @override
  String get collectorWave => 'Numéro Wave du collecteur';

  @override
  String get treasurerName => 'Nom du trésorier';

  @override
  String get treasurerWave => 'Numéro Wave du trésorier';

  @override
  String get treasurerOm => 'Numéro Orange Money du trésorier (facultatif)';

  @override
  String get sharePayment => 'Partager';

  @override
  String get bureau => 'Le bureau';

  @override
  String get addToBureau => 'Ajouter au bureau';

  @override
  String get position => 'Fonction (Président, Secrétaire…)';

  @override
  String get nPaymentDeclared => 'Paiement à vérifier';

  @override
  String get nPaymentConfirmed => 'Paiement confirmé';

  @override
  String get nPaymentRejected => 'Paiement refusé';

  @override
  String get nCampaign => 'Nouvelle collecte';

  @override
  String get excused => 'Empêchement';

  @override
  String markedBy(String name) {
    return 'Noté par $name';
  }

  @override
  String get takers => 'Qui prend les présences';

  @override
  String get gender => 'Sexe';

  @override
  String get male => 'Homme';

  @override
  String get female => 'Femme';

  @override
  String get bothGenders => 'Hommes et femmes';

  @override
  String get collectors => 'Collecteurs';

  @override
  String get addCollector => 'Ajouter un collecteur';

  @override
  String get sentWaiting => 'Envoyé, en attente de confirmation';

  @override
  String get purpose => 'Pour quoi ?';

  @override
  String get event => 'Évènement';

  @override
  String get social => 'Demande sociale';

  @override
  String get dahiraDay => 'Jour du dahira';

  @override
  String get handoverFor => 'Versement pour';

  @override
  String get weeklyCollection => 'Collecte du dahira';

  @override
  String percentReached(String percent) {
    return '$percent % atteint';
  }

  @override
  String get preview => 'Aperçu';

  @override
  String get editDraft => 'Modifier';

  @override
  String get stopDraft => 'Terminer l’enregistrement';

  @override
  String get kindEvent => 'Événement';

  @override
  String get kindChant => 'Chant';

  @override
  String get kindVideo => 'Vidéo';

  @override
  String get kindDua => 'Prière';

  @override
  String get kindConference => 'Conférence';

  @override
  String get channels => 'Chaînes';

  @override
  String get publications => 'Publications';

  @override
  String get addPost => 'Ajouter une publication';

  @override
  String get addChannel => 'Ajouter une chaîne';

  @override
  String get titleAndLink =>
      'Saisissez un titre ; le lien doit commencer par https://';

  @override
  String get visibleToAll => 'Visible aussi par les visiteurs';

  @override
  String get postHint => 'Écrivez une légende ou collez un lien';

  @override
  String get addFile => 'Ajouter une image, vidéo, audio ou PDF';

  @override
  String fileTooBig(int size) {
    return 'Fichier trop lourd ($size Mo). Maximum : 25 Mo.';
  }

  @override
  String get videoTooLong => 'La vidéo dépasse une minute.';

  @override
  String get unsupportedFile => 'Ce fichier ne peut pas être lu.';

  @override
  String get invalidLink => 'Ce lien n\'est pas valide.';

  @override
  String get swapNext => 'Échanger avec le suivant';

  @override
  String get chooseTreasurer => 'Choisir le trésorier parmi les membres';

  @override
  String get myDates => 'Mes dates d’accueil';

  @override
  String get clearAll => 'Tout effacer';

  @override
  String get removeFromPhone => 'Supprimer de mon téléphone';

  @override
  String get cancelSwap => 'Annuler ma demande';

  @override
  String get refuseSwap => 'Refuser l\'échange';

  @override
  String nSwapRequest(String name, String date) {
    return '$name demande un échange pour le $date.';
  }

  @override
  String nSwapRefused(String date) {
    return 'Échange refusé : vous gardez le $date.';
  }

  @override
  String nSwapDone(String date) {
    return 'Échange fait : vous n\'accueillez plus le $date.';
  }

  @override
  String get sharePost => 'Partager une photo ou un fichier';

  @override
  String get caption => 'Ajouter une légende…';

  @override
  String visibleDays(String days) {
    return 'Visible : $days jour(s)';
  }

  @override
  String get emojis => 'Émojis';

  @override
  String get writeText => 'Écrire un texte';

  @override
  String get changeFile => 'Choisir un autre fichier';

  @override
  String get editPost => 'Modifier la publication';

  @override
  String get takePicture => 'Prendre une photo';

  @override
  String get photosVideos => 'Photos et vidéos';

  @override
  String get documentAudio => 'Document ou audio';

  @override
  String get linkTitle => 'Titre (ex. : Canal Telegram Kourel 1)';

  @override
  String get checkConnection => 'Vérifiez votre connexion, puis réessayez.';

  @override
  String get upcomingPrograms => 'Programmes à venir';

  @override
  String get annualPrograms => 'Programmes annuels';

  @override
  String get addProgram => 'Ajouter un programme';

  @override
  String get programPeriod => 'Période de l\'année';

  @override
  String get programDate => 'Date (si connue)';

  @override
  String get dateUnknown => 'Date à confirmer';

  @override
  String get removeDate => 'Retirer la date';

  @override
  String get amountByCategory => 'Montant par catégorie';

  @override
  String get program => 'Programme annuel';

  @override
  String get mySass => 'Mes sass à collecter';

  @override
  String get sendNotice => 'Envoyer une notification';

  @override
  String get onlyUnpaid => 'Seulement ceux qui n\'ont pas fini de payer';

  @override
  String get handToTreasurer => 'Remettre au trésorier';

  @override
  String noticeSent(int count) {
    return 'Envoyé à $count personne(s)';
  }

  @override
  String get noCollector => 'Sans collecteur (trésorier)';

  @override
  String get solicit => 'Solliciter des diayanté';

  @override
  String get eachMember => 'Montant par membre';

  @override
  String get totalGoal => 'Objectif total';

  @override
  String get myShare => 'Ma part';

  @override
  String get myObligations => 'Mes obligations';

  @override
  String get readAloud => 'Lire à voix haute';

  @override
  String get editProfile => 'Modifier le profil';

  @override
  String get previous => 'Précédent';

  @override
  String get nextProposal => 'Suivant';

  @override
  String get proposal => 'Proposition';

  @override
  String get postpone => 'Reporter ce dahira';

  @override
  String get cancelDahira => 'Annuler ce dahira';

  @override
  String get exportPdf => 'Exporter en PDF';

  @override
  String get aboutDahira => 'Le dahira';

  @override
  String get qadrChoose => 'Choisir le 1er jour du Ramadan';

  @override
  String qadrNight(String d, String f, String n) {
    return 'Nuit du jeudi $d au vendredi $f (${n}e nuit)';
  }

  @override
  String get captionLabel => 'Légende';

  @override
  String get captionHint => 'Ajouter une légende (deux appuis)';

  @override
  String get moveUp => 'Monter';

  @override
  String get moveDown => 'Descendre';

  @override
  String get seeDues => 'Voir mes sass et assignations';

  @override
  String get unlockMoney => 'Déverrouillez pour voir l’argent';

  @override
  String get nNewPost => 'Nouvelle publication';
}
