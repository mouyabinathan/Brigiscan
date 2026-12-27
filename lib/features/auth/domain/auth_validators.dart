/// Règles de validation et traduction des erreurs d'authentification (EF-110, T-21).
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  /// Valide le format d'une adresse e-mail.
  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Veuillez saisir votre adresse e-mail.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Adresse e-mail invalide.';
    }
    return null;
  }

  /// Valide un mot de passe (8 caractères minimum selon EF-110).
  static String? validatePassword(String? value) {
    final pwd = value ?? '';
    if (pwd.isEmpty) {
      return 'Veuillez saisir un mot de passe.';
    }
    if (pwd.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    return null;
  }

  /// Valide le mot de passe à la connexion (non vide).
  static String? validateLoginPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return 'Veuillez saisir votre mot de passe.';
    }
    return null;
  }

  /// Valide le nom affiché lors de l'inscription ou de la mise à jour du profil.
  static String? validateDisplayName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Veuillez saisir votre nom.';
    }
    if (trimmed.length < 2) {
      return 'Le nom doit contenir au moins 2 caractères.';
    }
    return null;
  }

  /// Traduit les messages d'erreur techniques Supabase en messages clairs en français.
  static String mapErrorToFrench(String rawMessage) {
    final msg = rawMessage.toLowerCase();

    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid credentials')) {
      return 'E-mail ou mot de passe incorrect.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Veuillez confirmer votre adresse e-mail avant de vous connecter.';
    }
    if (msg.contains('user already registered') ||
        msg.contains('already exists')) {
      return 'Un compte existe déjà avec cette adresse e-mail.';
    }
    if (msg.contains('password should be at least') ||
        msg.contains('weak password')) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    if (msg.contains('rate limit') || msg.contains('too many requests')) {
      return 'Trop de tentatives. Veuillez patienter quelques instants.';
    }
    if (msg.contains('network') ||
        msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('failed to fetch') ||
        msg.contains('timeout')) {
      return 'Serveur injoignable. Vérifiez votre connexion ou continuez hors ligne.';
    }
    return 'Une erreur est survenue. Veuillez réessayer.';
  }
}
