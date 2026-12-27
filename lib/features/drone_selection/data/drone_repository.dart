import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../data/models/drone_model.dart';
import '../../../data/remote/supabase_service.dart';

const String _kCachedDronesKey = 'cached_drones_json';
const String _kDefaultDronesAsset = 'assets/data/drones_default.json';

/// Charge le catalogue des drones depuis Supabase (table `drones`),
/// avec cache local et repli sur `assets/data/drones_default.json` (EF-07, §4.1).
class DroneRepository {
  const DroneRepository({
    required this._client,
    required this._prefs,
  });

  final SupabaseClient? _client;
  final SharedPreferences _prefs;

  Future<List<DroneModel>> loadDrones() async {
    // 1. Essayer Supabase
    final client = _client;
    if (client != null) {
      try {
        final rows = await client
            .from('drones')
            .select(
              'id, name, label, description, endurance_min, speed_kmh, camera_mp, rotors, active',
            )
            .eq('active', true)
            .order('rotors')
            .timeout(const Duration(seconds: 4));

        final drones = (rows as List)
            .whereType<Map<String, dynamic>>()
            .map(DroneModel.fromJson)
            .where((d) => d.id.isNotEmpty)
            .toList();

        if (drones.isNotEmpty) {
          await _prefs.setString(
            _kCachedDronesKey,
            jsonEncode(drones.map((d) => d.toJson()).toList()),
          );
          return drones;
        }
      } catch (_) {
        // Repli silencieux sur le cache ou les données intégrées.
      }
    }

    // 2. Essayer le cache local
    final cachedRaw = _prefs.getString(_kCachedDronesKey);
    if (cachedRaw != null && cachedRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is List) {
          final drones = decoded
              .whereType<Map<String, dynamic>>()
              .map(DroneModel.fromJson)
              .where((d) => d.id.isNotEmpty)
              .toList();
          if (drones.isNotEmpty) return drones;
        }
      } catch (_) {
        // Ignorer un cache corrompu.
      }
    }

    // 3. Essayer le JSON intégré
    try {
      final raw = await rootBundle.loadString(_kDefaultDronesAsset);
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final drones = decoded
            .whereType<Map<String, dynamic>>()
            .map(DroneModel.fromJson)
            .where((d) => d.id.isNotEmpty)
            .toList();
        if (drones.isNotEmpty) return drones;
      }
    } catch (_) {
      // Fallback ultime en mémoire.
    }

    return DroneModel.fallbackCatalog;
  }
}

final droneRepositoryProvider = Provider<DroneRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return DroneRepository(client: client, prefs: prefs);
});

final droneCatalogProvider = FutureProvider<List<DroneModel>>((ref) async {
  return ref.watch(droneRepositoryProvider).loadDrones();
});
