/// Configuration Supabase injectée à la compilation via `--dart-define-from-file=env.json`.
///
/// Aucune clé secrète ni URL privée n'est codée en dur dans le dépôt (EB-05).
/// Seule la clé publique `anon` (ou `publishable`) est autorisée dans l'application.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Indique si les valeurs injectées au lancement sont valides.
  static bool get isConfigured => validate(url: url, anonKey: anonKey);

  /// Valide une paire URL / clé publique (HTTPS obligatoire — §6.4).
  static bool validate({required String url, required String anonKey}) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();

    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) return false;
    if (trimmedUrl.contains('VOTRE-PROJET')) return false;
    if (trimmedKey.contains('VOTRE-CLE')) return false;

    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;

    return true;
  }
}
