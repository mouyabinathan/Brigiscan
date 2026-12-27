import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../data/models/farm_model.dart';
import '../../../data/remote/supabase_service.dart';

const String _kCachedFarmKey = 'cached_farm_json';
const String _kDefaultFarmAsset = 'assets/data/farm_default.json';

/// Charge la configuration JSON de la ferme depuis Supabase (`farms`),
/// avec cache local et repli sur `assets/data/farm_default.json` (§4.4).
class FarmRepository {
  const FarmRepository({
    required this._client,
    required this._prefs,
  });

  final SupabaseClient? _client;
  final SharedPreferences _prefs;

  Future<FarmModel> loadFarm() async {
    final client = _client;
    if (client != null) {
      try {
        final data = await client
            .from('farms')
            .select('id, name, config')
            .eq('id', FarmModel.fallback.id)
            .maybeSingle()
            .timeout(const Duration(seconds: 4));

        if (data != null) {
          final farm = FarmModel.fromJson(data);
          await _prefs.setString(_kCachedFarmKey, jsonEncode(data));
          return farm;
        }
      } catch (_) {
        // Repli silencieux.
      }
    }

    final cached = _prefs.getString(_kCachedFarmKey);
    if (cached != null && cached.isNotEmpty) {
      try {
        final decoded = jsonDecode(cached);
        if (decoded is Map<String, dynamic>) {
          return FarmModel.fromJson(decoded);
        }
      } catch (_) {
        // Ignorer cache invalide.
      }
    }

    try {
      final raw = await rootBundle.loadString(_kDefaultFarmAsset);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return FarmModel.fromJson(decoded);
      }
    } catch (_) {
      // Fallback mémoire.
    }

    return FarmModel.fallback;
  }
}

final farmRepositoryProvider = Provider<FarmRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return FarmRepository(client: client, prefs: prefs);
});

final farmModelProvider = FutureProvider<FarmModel>((ref) async {
  return ref.watch(farmRepositoryProvider).loadFarm();
});
