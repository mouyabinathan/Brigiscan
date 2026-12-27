import '../../../data/models/farm_model.dart';
import '../../../data/models/flight_record.dart';

/// Phases de la machine à états du vol (§4.3).
enum FlightPhase {
  takeoff,
  exploration,
  scanning,
  manual,
  landing,
  finished;

  String get frenchTitle => switch (this) {
        FlightPhase.takeoff => 'Décollage',
        FlightPhase.exploration => 'Exploration de la ferme',
        FlightPhase.scanning => 'Scan des cultures',
        FlightPhase.manual => 'Pilotage manuel',
        FlightPhase.landing => 'Atterrissage',
        FlightPhase.finished => 'Vol terminé',
      };
}

/// Trois modes de vue du vol (EF-21).
enum FlightViewMode {
  follow,
  camera,
  map;

  String get frenchLabel => switch (this) {
        FlightViewMode.follow => 'Suivi',
        FlightViewMode.camera => 'Caméra',
        FlightViewMode.map => 'Carte',
      };
}

/// État temps réel de la simulation de vol et de scan (EF-20 à EF-83).
class FlightState {
  const FlightState({
    required this.flightId,
    required this.startedAt,
    required this.batteryStart,
    required this.batteryPercent,
    this.phase = FlightPhase.takeoff,
    this.previousAutoPhase = FlightPhase.exploration,
    this.viewMode = FlightViewMode.follow,
    this.speedMultiplier = 1.0,
    this.phaseProgress = 0.0,
    this.droneX = 0.16,
    this.droneY = 0.80,
    this.droneTilt = 0.0,
    this.heightM = 0.0,
    this.speedKmh = 0.0,
    this.satellites = 17,
    this.signalBars = 4,
    this.distanceM = 0.0,
    this.durationSeconds = 0.0,
    this.cameraRecSeconds = 0.0,
    this.rotorAngle = 0.0,
    this.isPaused = false,
    this.lowBatteryWarningShown = false,
    this.autoLandLowBattery = false,
    this.zoom = 1.0,
    this.panOffsetX = 0.0,
    this.panOffsetY = 0.0,
    this.scanTrail = const [],
    this.detectedAnomalies = const [],
    this.detections = const [],
    this.infoBubble,
    this.alertBanner,
    this.completedRecord,
  });

  final String flightId;
  final DateTime startedAt;
  final int batteryStart;
  final double batteryPercent;
  final FlightPhase phase;
  final FlightPhase previousAutoPhase;
  final FlightViewMode viewMode;
  final double speedMultiplier;
  final double phaseProgress;
  final double droneX;
  final double droneY;
  final double droneTilt;
  final double heightM;
  final double speedKmh;
  final int satellites;
  final int signalBars;
  final double distanceM;
  final double durationSeconds;
  final double cameraRecSeconds;
  final double rotorAngle;
  final bool isPaused;
  final bool lowBatteryWarningShown;
  final bool autoLandLowBattery;
  final double zoom;
  final double panOffsetX;
  final double panOffsetY;
  final List<FarmPoint> scanTrail;
  final List<FarmAnomaly> detectedAnomalies;
  final List<DetectionRecord> detections;
  final String? infoBubble;
  final String? alertBanner;
  final FlightRecord? completedRecord;

  int get batteryInt => batteryPercent.round().clamp(0, 100);
  int get pestCount =>
      detectedAnomalies.where((a) => a.type == AnomalyType.pest).length;
  int get unhealthyCount =>
      detectedAnomalies.where((a) => a.type == AnomalyType.unhealthy).length;
  int get otherCount =>
      detectedAnomalies.where((a) => a.type == AnomalyType.other).length;

  /// EF-35 : bouton « Piloter » désactivé pendant le décollage / atterrissage / fin.
  bool get canFlyManually =>
      phase == FlightPhase.exploration || phase == FlightPhase.scanning;

  /// EF-36 : bouton « Atterrir » actif dès que la montée commence.
  bool get canLandNow =>
      phase != FlightPhase.landing &&
      phase != FlightPhase.finished &&
      (heightM > 0.2 || phaseProgress > 0.02);

  String get statusTitle =>
      phase == FlightPhase.manual ? 'Vous pilotez' : 'Pilote automatique actif';

  String get subtitle {
    return switch (phase) {
      FlightPhase.takeoff => 'Montée ${heightM.round()} m',
      FlightPhase.exploration => 'Survol de la ferme',
      FlightPhase.scanning =>
        'North Wheat · ${(phaseProgress * 100).round()} % de la parcelle',
      FlightPhase.manual => 'Contrôle manuel · ${heightM.round()} m',
      FlightPhase.landing => 'Descente vers l\'héliport',
      FlightPhase.finished => 'Drone posé · moteurs arrêtés',
    };
  }

  FlightState copyWith({
    FlightPhase? phase,
    FlightPhase? previousAutoPhase,
    FlightViewMode? viewMode,
    double? speedMultiplier,
    double? phaseProgress,
    double? droneX,
    double? droneY,
    double? droneTilt,
    double? heightM,
    double? speedKmh,
    int? satellites,
    int? signalBars,
    double? distanceM,
    double? durationSeconds,
    double? cameraRecSeconds,
    double? rotorAngle,
    double? batteryPercent,
    bool? isPaused,
    bool? lowBatteryWarningShown,
    bool? autoLandLowBattery,
    double? zoom,
    double? panOffsetX,
    double? panOffsetY,
    List<FarmPoint>? scanTrail,
    List<FarmAnomaly>? detectedAnomalies,
    List<DetectionRecord>? detections,
    String? infoBubble,
    bool clearInfoBubble = false,
    String? alertBanner,
    bool clearAlertBanner = false,
    FlightRecord? completedRecord,
  }) {
    return FlightState(
      flightId: flightId,
      startedAt: startedAt,
      batteryStart: batteryStart,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      phase: phase ?? this.phase,
      previousAutoPhase: previousAutoPhase ?? this.previousAutoPhase,
      viewMode: viewMode ?? this.viewMode,
      speedMultiplier: speedMultiplier ?? this.speedMultiplier,
      phaseProgress: phaseProgress ?? this.phaseProgress,
      droneX: droneX ?? this.droneX,
      droneY: droneY ?? this.droneY,
      droneTilt: droneTilt ?? this.droneTilt,
      heightM: heightM ?? this.heightM,
      speedKmh: speedKmh ?? this.speedKmh,
      satellites: satellites ?? this.satellites,
      signalBars: signalBars ?? this.signalBars,
      distanceM: distanceM ?? this.distanceM,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      cameraRecSeconds: cameraRecSeconds ?? this.cameraRecSeconds,
      rotorAngle: rotorAngle ?? this.rotorAngle,
      isPaused: isPaused ?? this.isPaused,
      lowBatteryWarningShown:
          lowBatteryWarningShown ?? this.lowBatteryWarningShown,
      autoLandLowBattery: autoLandLowBattery ?? this.autoLandLowBattery,
      zoom: zoom ?? this.zoom,
      panOffsetX: panOffsetX ?? this.panOffsetX,
      panOffsetY: panOffsetY ?? this.panOffsetY,
      scanTrail: scanTrail ?? this.scanTrail,
      detectedAnomalies: detectedAnomalies ?? this.detectedAnomalies,
      detections: detections ?? this.detections,
      infoBubble: clearInfoBubble ? null : (infoBubble ?? this.infoBubble),
      alertBanner: clearAlertBanner ? null : (alertBanner ?? this.alertBanner),
      completedRecord: completedRecord ?? this.completedRecord,
    );
  }
}
