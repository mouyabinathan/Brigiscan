import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../data/models/farm_model.dart';
import '../../../data/models/flight_record.dart';
import '../../../data/remote/supabase_service.dart';

const String _kPendingFlightsKey = 'pending_flights_queue_json';

/// Résumé statistique de l'historique (RPC `get_my_flight_stats` — EB-07).
class FlightStats {
  const FlightStats({
    this.totalFlights = 0,
    this.totalDurationS = 0,
    this.totalDistanceM = 0,
    this.pestCount = 0,
    this.unhealthyCount = 0,
    this.otherCount = 0,
  });

  final int totalFlights;
  final int totalDurationS;
  final double totalDistanceM;
  final int pestCount;
  final int unhealthyCount;
  final int otherCount;

  int get totalAlerts => pestCount + unhealthyCount + otherCount;

  factory FlightStats.fromFlights(List<FlightRecord> flights) {
    var dur = 0;
    var dist = 0.0;
    var pest = 0;
    var unhealthy = 0;
    var other = 0;
    for (final f in flights) {
      dur += f.durationS;
      dist += f.distanceM;
      pest += f.pestCount;
      unhealthy += f.unhealthyCount;
      other += f.otherCount;
    }
    return FlightStats(
      totalFlights: flights.length,
      totalDurationS: dur,
      totalDistanceM: dist,
      pestCount: pest,
      unhealthyCount: unhealthy,
      otherCount: other,
    );
  }

  factory FlightStats.fromRpcRow(Map<String, dynamic> row) {
    return FlightStats(
      totalFlights: (row['total_flights'] as num?)?.round() ?? 0,
      totalDurationS: (row['total_duration_s'] as num?)?.round() ?? 0,
      totalDistanceM: (row['total_distance_m'] as num?)?.toDouble() ?? 0,
      pestCount: (row['pest_count'] as num?)?.round() ?? 0,
      unhealthyCount: (row['unhealthy_count'] as num?)?.round() ?? 0,
      otherCount: (row['other_count'] as num?)?.round() ?? 0,
    );
  }
}

/// Entrée légère d'un étudiant pour le filtre enseignant (EF-115).
class StudentSummary {
  const StudentSummary({required this.id, required this.displayName});
  final String id;
  final String displayName;
}

/// Vol enrichi avec le nom du pilote (utile en vue enseignant).
class FlightListEntry {
  const FlightListEntry({required this.record, this.ownerName});
  final FlightRecord record;
  final String? ownerName;
}

/// Persistance des vols & détections dans Supabase avec file hors ligne
/// persistante et idempotente par UUID client (EF-120 à EF-125, EB-07).
class FlightRepository {
  const FlightRepository({
    required this._client,
    required this._prefs,
  });

  final SupabaseClient? _client;
  final SharedPreferences _prefs;

  List<FlightRecord> loadPendingQueue() {
    final raw = _prefs.getString(_kPendingFlightsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(FlightRecord.fromJson)
            .toList();
      }
    } catch (_) {
      // Ignorer une file corrompue.
    }
    return const [];
  }

  Future<void> _savePendingQueue(List<FlightRecord> items) async {
    await _prefs.setString(
      _kPendingFlightsKey,
      jsonEncode(items.map((r) => r.toLocalJson()).toList()),
    );
  }

  Future<void> enqueueLocal(FlightRecord record) async {
    final queue = List<FlightRecord>.from(loadPendingQueue());
    queue.removeWhere((item) => item.id == record.id);
    queue.insert(0, record.copyWith(pendingSync: true));
    await _savePendingQueue(queue);
  }

  Future<void> removeFromQueue(String flightId) async {
    final queue = List<FlightRecord>.from(loadPendingQueue());
    queue.removeWhere((item) => item.id == flightId);
    await _savePendingQueue(queue);
  }

  /// Enregistre dans Supabase si possible ; sinon place en file locale hors ligne.
  /// Retourne `true` si synchronisé immédiatement, `false` si mis en attente.
  Future<bool> saveOrQueueFlight(FlightRecord record) async {
    final client = _client;
    final authUser = client?.auth.currentUser;

    if (client == null || authUser == null || record.userId == 'offline-guest') {
      await enqueueLocal(record);
      return false;
    }

    try {
      await _uploadFlightToSupabase(client, record, authUser.id);
      await removeFromQueue(record.id);
      return true;
    } catch (_) {
      await enqueueLocal(record);
      return false;
    }
  }

  /// Envoie tous les vols en attente dans la file vers Supabase sans doublon (EF-125).
  Future<int> syncPendingFlights() async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) return 0;

    final queue = loadPendingQueue();
    if (queue.isEmpty) return 0;

    var syncedCount = 0;
    final remaining = <FlightRecord>[];

    for (final record in queue) {
      // Rattache un vol effectué hors ligne à l'utilisateur actuellement connecté.
      final ownerId =
          (record.userId.isEmpty || record.userId == 'offline-guest')
              ? authUser.id
              : record.userId;

      if (ownerId != authUser.id) {
        remaining.add(record);
        continue;
      }

      try {
        await _uploadFlightToSupabase(client, record, ownerId);
        syncedCount++;
      } catch (_) {
        remaining.add(record);
      }
    }

    await _savePendingQueue(remaining);
    return syncedCount;
  }

  Future<void> _uploadFlightToSupabase(
    SupabaseClient client,
    FlightRecord record,
    String userId,
  ) async {
    final payload = {
      ...record.toDbJson(),
      'user_id': userId,
    };

    // upsert sur la clé primaire `id` (UUID client) -> zéro doublon (EF-125)
    await client
        .from('flights')
        .upsert(payload, onConflict: 'id')
        .timeout(const Duration(seconds: 8));

    if (record.detections.isNotEmpty) {
      final detectionRows = record.detections
          .map(
            (d) => {
              ...d.toDbJson(),
              'flight_id': record.id,
            },
          )
          .toList();

      await client
          .from('detections')
          .upsert(detectionRows, onConflict: 'id')
          .timeout(const Duration(seconds: 8));
    }
  }

  /// Charge l'historique (propriétaire ou tous les étudiants si enseignant — EF-115, EF-121).
  Future<({List<FlightListEntry> entries, List<StudentSummary> students})>
      fetchFlights({
    required bool isTeacher,
    required String currentUserId,
  }) async {
    final pending = loadPendingQueue();
    final remoteEntries = <FlightListEntry>[];
    final studentMap = <String, String>{};

    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      try {
        final droneRows = await client
            .from('drones')
            .select('id, name')
            .timeout(const Duration(seconds: 5));
        final droneNames = <String, String>{};
        for (final r in (droneRows as List).whereType<Map<String, dynamic>>()) {
          final id = r['id'] as String?;
          final name = r['name'] as String?;
          if (id != null && name != null) droneNames[id] = name;
        }

        if (isTeacher) {
          final profileRows = await client
              .from('profiles')
              .select('id, display_name, role')
              .timeout(const Duration(seconds: 5));
          for (final p
              in (profileRows as List).whereType<Map<String, dynamic>>()) {
            final id = p['id'] as String?;
            final name = (p['display_name'] as String?)?.trim();
            final role = p['role'] as String?;
            if (id != null) {
              studentMap[id] =
                  (name != null && name.isNotEmpty) ? name : 'Étudiant';
              if (role == 'student' && !studentMap.containsKey(id)) {
                studentMap[id] = 'Étudiant';
              }
            }
          }
        }

        final query = client
            .from('flights')
            .select(
              'id, user_id, drone_id, farm_id, started_at, ended_at, duration_s, distance_m, battery_start, battery_end, status, detections(id, flight_id, type, field_name, position, detected_at)',
            )
            .order('started_at', ascending: false);

        final rows = await query.timeout(const Duration(seconds: 8));
        for (final row in (rows as List).whereType<Map<String, dynamic>>()) {
          final droneId = row['drone_id'] as String?;
          final userId = row['user_id'] as String?;
          final record = FlightRecord.fromJson(
            row,
            droneNameOverride: droneNames[droneId],
            farmNameOverride: FarmModel.fallback.name,
          );
          remoteEntries.add(
            FlightListEntry(
              record: record,
              ownerName: isTeacher ? (studentMap[userId] ?? 'Étudiant') : null,
            ),
          );
        }
      } catch (_) {
        // Hors ligne : on affichera au moins la file locale.
      }
    }

    // Fusion sans doublon (remote + pending local)
    final mergedById = <String, FlightListEntry>{};
    for (final entry in remoteEntries) {
      mergedById[entry.record.id] = entry;
    }
    for (final p in pending) {
      mergedById.putIfAbsent(
        p.id,
        () => FlightListEntry(
          record: p.copyWith(pendingSync: true),
          ownerName: isTeacher ? 'En attente (local)' : null,
        ),
      );
    }

    final merged = mergedById.values.toList()
      ..sort((a, b) => b.record.startedAt.compareTo(a.record.startedAt));

    final students = studentMap.entries
        .map((e) => StudentSummary(id: e.key, displayName: e.value))
        .toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));

    return (entries: merged, students: students);
  }

  /// Appelle la RPC `get_my_flight_stats()` (EB-07) avec repli local hors ligne.
  Future<FlightStats> fetchStats({
    required bool isTeacher,
    required List<FlightRecord> displayedFlights,
  }) async {
    final client = _client;
    if (!isTeacher && client != null && client.auth.currentUser != null) {
      try {
        final raw = await client
            .rpc('get_my_flight_stats')
            .timeout(const Duration(seconds: 5));
        if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
          return FlightStats.fromRpcRow(raw.first as Map<String, dynamic>);
        }
      } catch (_) {
        // Repli local.
      }
    }
    return FlightStats.fromFlights(displayedFlights);
  }

  /// Supprime un vol (file locale + Supabase si synchronisé — EF-124).
  Future<void> deleteFlight(FlightRecord record) async {
    await removeFromQueue(record.id);
    final client = _client;
    if (client != null &&
        client.auth.currentUser != null &&
        !record.pendingSync) {
      await client
          .from('flights')
          .delete()
          .eq('id', record.id)
          .timeout(const Duration(seconds: 8));
    }
  }
}

final flightRepositoryProvider = Provider<FlightRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return FlightRepository(client: client, prefs: prefs);
});
