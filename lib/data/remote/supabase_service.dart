import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

/// État courant de la connexion au backend Supabase (EB-10, EB-12).
enum SupabaseConnectionStatus {
  /// `env.json` non fourni ou placeholders non remplacés : mode local seul.
  unconfigured,

  /// Client initialisé, vérification réseau non encore terminée.
  initialized,

  /// Connexion au serveur validée.
  connected,

  /// Serveur injoignable, hors ligne ou projet gratuit en pause.
  offlineOrPaused,
}

/// Service centralisant l'initialisation et la vérification légère de Supabase.
abstract final class SupabaseService {
  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  /// Initialise Supabase si la configuration est présente et valide.
  /// Ne lève jamais d'exception pour ne pas bloquer l'app hors ligne (§8).
  static Future<SupabaseConnectionStatus> initializeIfConfigured() async {
    if (!SupabaseConfig.isConfigured) {
      return SupabaseConnectionStatus.unconfigured;
    }

    if (_isInitialized) {
      return SupabaseConnectionStatus.initialized;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConfig.url.trim(),
        publishableKey: SupabaseConfig.anonKey.trim(),
      );
      _isInitialized = true;
      return SupabaseConnectionStatus.initialized;
    } catch (_) {
      _isInitialized = false;
      return SupabaseConnectionStatus.offlineOrPaused;
    }
  }

  /// Retourne le client Supabase s'il a été initialisé, sinon `null`.
  static SupabaseClient? get clientOrNull {
    if (!_isInitialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Vérification ponctuelle et légère (lecture publique de 1 ligne sur `drones`,
  /// timeout de 5 s — respecte EB-11 et évite toute requête en boucle).
  static Future<SupabaseConnectionStatus> checkHealth() async {
    if (!SupabaseConfig.isConfigured) {
      return SupabaseConnectionStatus.unconfigured;
    }

    final client = clientOrNull;
    if (client == null) {
      return SupabaseConnectionStatus.offlineOrPaused;
    }

    try {
      await client
          .from('drones')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 5));
      return SupabaseConnectionStatus.connected;
    } catch (_) {
      return SupabaseConnectionStatus.offlineOrPaused;
    }
  }
}

/// Client Supabase exposé via Riverpod (`null` en mode hors ligne / non configuré).
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  return SupabaseService.clientOrNull;
});

/// État initial de connexion injecté dans `ProviderScope` au démarrage.
final initialSupabaseStatusProvider = Provider<SupabaseConnectionStatus>((ref) {
  return SupabaseConnectionStatus.unconfigured;
});

/// Contrôleur Riverpod exposant l'état de connexion Supabase.
class SupabaseStatusController extends Notifier<SupabaseConnectionStatus> {
  @override
  SupabaseConnectionStatus build() {
    return ref.watch(initialSupabaseStatusProvider);
  }

  Future<void> refresh() async {
    final next = await SupabaseService.checkHealth();
    state = next;
  }
}

final supabaseStatusProvider =
    NotifierProvider<SupabaseStatusController, SupabaseConnectionStatus>(
  SupabaseStatusController.new,
);
