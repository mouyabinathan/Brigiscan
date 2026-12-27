/// Textes centralisés de l'application (interface et annonce d'anniversaire en français).
///
/// Choix retenu : français partout (§1.5 du cahier des charges).
/// La séparation des textes facilite d'éventuelles traductions ultérieures.
abstract final class AppStrings {
  // Application
  static const String appName = 'Brigi+ Scan';
  static const String appTagline = 'Simulateur de drone agricole';

  // Actions communes
  static const String continueLabel = 'Continuer';
  static const String skip = 'Passer';
  static const String back = 'Retour';
  static const String save = 'Enregistrer';
  static const String toggleTheme = 'Changer de thème';

  // Splash
  static const String splashTitle = 'Démarrage';
  static const String splashSubtitle = 'Chargement de Brigi+ Scan…';

  // Authentification (EF-110 à EF-112)
  static const String authTitle = 'Connexion';
  static const String authSignInTab = 'Connexion';
  static const String authSignUpTab = 'Inscription';
  static const String authSubtitle =
      'Connectez-vous pour enregistrer vos vols et vos rapports.';
  static const String authSignUpSubtitle =
      'Créez votre compte pour sauvegarder vos simulations.';
  static const String authResetTitle = 'Mot de passe oublié';
  static const String authResetSubtitle =
      'Saisissez votre adresse e-mail pour recevoir un lien de réinitialisation.';
  static const String emailLabel = 'Adresse e-mail';
  static const String emailHint = 'exemple@eces.cg';
  static const String passwordLabel = 'Mot de passe';
  static const String passwordHint = 'Au moins 8 caractères';
  static const String displayNameLabel = 'Nom affiché';
  static const String displayNameHint = 'Ex. Nathan';
  static const String signInAction = 'Se connecter';
  static const String signUpAction = 'Créer mon compte';
  static const String sendResetLink = 'Envoyer le lien';
  static const String forgotPassword = 'Mot de passe oublié ?';
  static const String backToSignIn = 'Retour à la connexion';
  static const String continueOffline = 'Continuer hors ligne';
  static const String showPassword = 'Afficher le mot de passe';
  static const String hidePassword = 'Masquer le mot de passe';

  // Accueil (EF-114)
  static const String homeTitle = 'Accueil';
  static const String homeSubtitle =
      'Prêt pour votre prochain scan agricole.';
  static const String newFlight = 'Nouveau vol';
  static const String newFlightSubtitle =
      'Choisir un drone, vérifier et décoller';
  static const String myFlights = 'Mes vols';
  static const String myFlightsSubtitle =
      'Historique et rapports de détection';

  // Profil (EF-113)
  static const String profileTitle = 'Profil';
  static const String roleLabel = 'Rôle';
  static const String appearanceLabel = 'Apparence';
  static const String darkModeLabel = 'Mode sombre';
  static const String signOutAction = 'Se déconnecter';
  static const String teacherReadOnlyNote =
      'Accès enseignant : consultation en lecture seule des vols étudiants.';
  static const String offlineProfileNote =
      'Session hors ligne : connectez-vous pour synchroniser vos vols.';

  // Écrans suivants (étapes à venir)
  static const String chooseDroneTitle = 'Choisissez votre drone';
  static const String chooseDroneSubtitle =
      'Comparez les modèles et sélectionnez un drone.';
  static const String closeLabel = 'Fermer';
  static const String flightUnit = 'min de vol';
  static const String speedUnit = 'km/h';
  static const String cameraUnit = 'MP';

  static const String preflightTitle = 'Contrôle avant vol';
  static const String preflightSubtitle =
      'Vérifications batterie, hélices et GPS.';
  static const String batteryLabel = 'Batterie';
  static const String propellersLabel = 'Hélices';
  static const String gpsLabel = 'GPS';
  static const String chargeToFull = 'Charger à 100 %';
  static const String chargedLabel = 'Batterie chargée';
  static const String waitingLabel = 'En attente';
  static const String runningChecks = 'Vérifications en cours…';
  static const String checkingButton = 'Vérification…';
  static const String checksPassed = 'Prêt pour le décollage';
  static const String takeoffAction = 'Décoller';
  static const String retryChecks = 'Relancer les vérifications';
  static const String lowBatteryError =
      'Batterie trop faible (< 20 %). Rechargez le drone avant de décoller.';
  static const String lowGpsError =
      'Signal GPS insuffisant (< 6 satellites). Veuillez relancer la recherche.';

  static const String flightTitle = 'Simulation de vol';
  static const String flightSubtitle =
      'Décollage, exploration et scan des cultures.';

  static const String historyTitle = 'Mes vols';
  static const String historySubtitle =
      'Historique des vols et rapports de scan.';

  // État backend Supabase (EB-10, EB-12)
  static const String backendUnconfigured = 'Mode local (Supabase non configuré)';
  static const String backendInitialized = 'Vérification Supabase…';
  static const String backendConnected = 'Supabase connecté';
  static const String backendOffline =
      'Serveur Supabase injoignable ou en pause (mode hors ligne actif)';
  static const String retryConnection = 'Tester la connexion';

  // Annonce d'anniversaire par défaut (français — §3.10 & §4.6)
  static const String birthdayTitle = 'Joyeux anniversaire !';
  static const String birthdayRecipient = 'Monsieur Gaëtan MVIBUNDULU';
  static const String birthdayMessage =
      "Toute l'équipe Brigi+ Scan vous souhaite une merveilleuse journée.";
  static const String previewBirthday = "Aperçu de l'annonce d'anniversaire";
  static const String previewBirthdaySubtitle =
      'Mode démonstration pour la soutenance';
}
