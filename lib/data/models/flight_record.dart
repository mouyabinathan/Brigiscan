import 'dart:math' as math;

import 'farm_model.dart';

/// Statut final d'un vol enregistré en base (`public.flights.status`).
enum FlightStatus {
  completed,
  abandoned,
  landedLowBattery;

  String get dbValue => switch (this) {
        FlightStatus.completed => 'completed',
        FlightStatus.abandoned => 'abandoned',
        FlightStatus.landedLowBattery => 'landed_low_battery',
      };

  static FlightStatus fromDb(String? raw) {
    return switch (raw) {
      'abandoned' => FlightStatus.abandoned,
      'landed_low_battery' => FlightStatus.landedLowBattery,
      _ => FlightStatus.completed,
    };
  }

  String get frenchLabel => switch (this) {
        FlightStatus.completed => 'Terminé',
        FlightStatus.abandoned => 'Abandonné',
        FlightStatus.landedLowBattery => 'Atterrissage batterie faible',
      };
}

/// Détection individuelle d'une anomalie pendant le vol (EF-120).
class DetectionRecord {
  const DetectionRecord({
    required this.id,
    required this.flightId,
    required this.type,
    required this.fieldName,
    required this.x,
    required this.y,
    required this.detectedAt,
  });

  final String id;
  final String flightId;
  final AnomalyType type;
  final String fieldName;
  final double x;
  final double y;
  final DateTime detectedAt;

  Map<String, dynamic> toDbJson() {
    return {
      'id': id,
      'flight_id': flightId,
      'type': type.dbValue,
      'field_name': fieldName,
      'position': {'x': x, 'y': y},
      'detected_at': detectedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => toDbJson();

  factory DetectionRecord.fromJson(Map<String, dynamic> json) {
    final pos = json['position'] as Map<String, dynamic>?;
    return DetectionRecord(
      id: (json['id'] as String?) ?? generateUuidV4(),
      flightId: (json['flight_id'] as String?) ?? '',
      type: AnomalyType.fromDb(json['type'] as String?),
      fieldName: (json['field_name'] as String?) ?? 'North Wheat',
      x: (pos?['x'] as num?)?.toDouble() ?? 0.5,
      y: (pos?['y'] as num?)?.toDouble() ?? 0.3,
      detectedAt: DateTime.tryParse((json['detected_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Enregistrement complet d'un vol (EF-83, EF-120, EF-125).
class FlightRecord {
  const FlightRecord({
    required this.id,
    required this.userId,
    required this.droneId,
    required this.droneName,
    required this.farmId,
    required this.farmName,
    required this.startedAt,
    required this.endedAt,
    required this.durationS,
    required this.distanceM,
    required this.batteryStart,
    required this.batteryEnd,
    required this.status,
    required this.detections,
    this.scannedFields = const ['North Wheat'],
    this.pendingSync = false,
  });

  final String id;
  final String userId;
  final String droneId;
  final String droneName;
  final String farmId;
  final String farmName;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationS;
  final double distanceM;
  final int batteryStart;
  final int batteryEnd;
  final FlightStatus status;
  final List<DetectionRecord> detections;
  final List<String> scannedFields;
  final bool pendingSync;

  int get pestCount =>
      detections.where((d) => d.type == AnomalyType.pest).length;
  int get unhealthyCount =>
      detections.where((d) => d.type == AnomalyType.unhealthy).length;
  int get otherCount =>
      detections.where((d) => d.type == AnomalyType.other).length;
  int get totalAlerts => detections.length;

  FlightRecord copyWith({bool? pendingSync}) {
    return FlightRecord(
      id: id,
      userId: userId,
      droneId: droneId,
      droneName: droneName,
      farmId: farmId,
      farmName: farmName,
      startedAt: startedAt,
      endedAt: endedAt,
      durationS: durationS,
      distanceM: distanceM,
      batteryStart: batteryStart,
      batteryEnd: batteryEnd,
      status: status,
      detections: detections,
      scannedFields: scannedFields,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  Map<String, dynamic> toDbJson() {
    return {
      'id': id,
      'user_id': userId,
      'drone_id': droneId,
      'farm_id': farmId,
      'started_at': startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
      'duration_s': durationS,
      'distance_m': distanceM,
      'battery_start': batteryStart,
      'battery_end': batteryEnd,
      'status': status.dbValue,
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      ...toDbJson(),
      'drone_name': droneName,
      'farm_name': farmName,
      'scanned_fields': scannedFields,
      'pending_sync': pendingSync,
      'detections': detections.map((d) => d.toLocalJson()).toList(),
    };
  }

  factory FlightRecord.fromJson(
    Map<String, dynamic> json, {
    String? droneNameOverride,
    String? farmNameOverride,
  }) {
    final rawDetections = (json['detections'] as List?) ?? const [];
    final detections = rawDetections
        .whereType<Map<String, dynamic>>()
        .map(DetectionRecord.fromJson)
        .toList();

    final rawFields = (json['scanned_fields'] as List?) ?? const [];
    final scannedFields = rawFields.whereType<String>().toList();

    return FlightRecord(
      id: (json['id'] as String?) ?? generateUuidV4(),
      userId: (json['user_id'] as String?) ?? '',
      droneId: (json['drone_id'] as String?) ?? 'kestrel-h6',
      droneName: droneNameOverride ??
          (json['drone_name'] as String?) ??
          (json['drone_id'] as String?) ??
          'Drone',
      farmId: (json['farm_id'] as String?) ?? 'default-farm',
      farmName: farmNameOverride ??
          (json['farm_name'] as String?) ??
          'Ferme Brigi+ Nord',
      startedAt: DateTime.tryParse((json['started_at'] as String?) ?? '') ??
          DateTime.now(),
      endedAt: DateTime.tryParse((json['ended_at'] as String?) ?? '') ??
          DateTime.now(),
      durationS: (json['duration_s'] as num?)?.round() ?? 0,
      distanceM: (json['distance_m'] as num?)?.toDouble() ?? 0,
      batteryStart: (json['battery_start'] as num?)?.round() ?? 64,
      batteryEnd: (json['battery_end'] as num?)?.round() ?? 50,
      status: FlightStatus.fromDb(json['status'] as String?),
      detections: detections,
      scannedFields:
          scannedFields.isNotEmpty ? scannedFields : const ['North Wheat'],
      pendingSync: json['pending_sync'] is bool
          ? json['pending_sync'] as bool
          : false,
    );
  }
}

/// Génère un UUID v4 côté client (sans dépendance externe) pour éviter les
/// doublons lors de la synchronisation hors ligne (EF-125).
String generateUuidV4() {
  final random = math.Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int v) => v.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
}
