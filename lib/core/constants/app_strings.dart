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
  static const String toggleTheme = 'Changer de thème';

  // Écrans temporaires (étape 2)
  static const String splashTitle = 'Démarrage';
  static const String splashSubtitle = 'Chargement de Brigi+ Scan…';

  static const String authTitle = 'Connexion';
  static const String authSubtitle =
      'Connectez-vous pour enregistrer vos vols et vos rapports.';

  static const String homeTitle = 'Accueil';
  static const String homeSubtitle =
      'Prêt pour votre prochain scan agricole.';
  static const String newFlight = 'Nouveau vol';
  static const String myFlights = 'Mes vols';

  static const String chooseDroneTitle = 'Choisissez votre drone';
  static const String chooseDroneSubtitle =
      'Comparez les modèles et sélectionnez un drone.';

  static const String preflightTitle = 'Contrôle avant vol';
  static const String preflightSubtitle =
      'Vérifications batterie, hélices et GPS.';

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
}
