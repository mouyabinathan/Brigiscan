import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../data/models/announcement.dart';
import '../../../data/remote/supabase_service.dart';

const String _kCachedAnnouncementKey = 'cached_announcement_json';
const String _kDefaultAssetPath = 'assets/data/birthday_default.json';

/// Charge l'annonce d'anniversaire depuis Supabase (lecture publique avant auth),
/// avec cache local et repli sur `assets/data/birthday_default.json` (EF-101, T-16, T-17).
class AnnouncementRepository {
  const AnnouncementRepository({
    required this._client,
    required this._prefs,
  });

  final SupabaseClient? _client;
  final SharedPreferences _prefs;

  Future<Announcement> loadAnnouncement() async {
    // 1. Essayer Supabase (lecture publique, timeout court pour rester fluide)
    final client = _client;
    if (client != null) {
      try {
        final data = await client
            .from('announcements')
            .select('id, title, name, message, month, day, enabled')
            .eq('id', Announcement.fallback.id)
            .maybeSingle()
            .timeout(const Duration(seconds: 4));

        if (data != null) {
          final announcement = Announcement.fromJson(data);
          await _prefs.setString(
            _kCachedAnnouncementKey,
            jsonEncode(announcement.toJson()),
          );
          return announcement;
        }
      } catch (_) {
        // Repli silencieux sur le cache ou le JSON intégré.
      }
    }

    // 2. Essayer la copie locale mise en cache
    final cachedRaw = _prefs.getString(_kCachedAnnouncementKey);
    if (cachedRaw != null && cachedRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is Map<String, dynamic>) {
          return Announcement.fromJson(decoded);
        }
      } catch (_) {
        // Ignorer un cache corrompu.
      }
    }

    // 3. Essayer le fichier local intégré (birthday_default.json)
    try {
      final raw = await rootBundle.loadString(_kDefaultAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Announcement.fromJson(decoded);
      }
    } catch (_) {
      // Fallback ultime en mémoire.
    }

    return Announcement.fallback;
  }
}

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return AnnouncementRepository(client: client, prefs: prefs);
});

final announcementProvider = FutureProvider<Announcement>((ref) async {
  return ref.watch(announcementRepositoryProvider).loadAnnouncement();
});
