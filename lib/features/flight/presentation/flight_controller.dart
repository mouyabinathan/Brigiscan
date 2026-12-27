import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/drone_model.dart';
import '../../../data/models/farm_model.dart';
import '../../../data/models/flight_record.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../drone_selection/presentation/drone_selection_controller.dart';
import '../../preflight/presentation/preflight_controller.dart';
import '../data/farm_repository.dart';
import '../domain/flight_state.dart';

/// Tampon local en mémoire des vols terminés pendant la session
/// (sera relié à Supabase + file hors ligne persistante à l'étape 11).
class RecordedFlightsBufferController extends Notifier<List<FlightRecord>> {
  @override
  List<FlightRecord> build() => const [];

  void addRecord(FlightRecord record) {
    state = [record, ...state];
  }
}

final recordedFlightsBufferProvider =
    NotifierProvider<RecordedFlightsBufferController, List<FlightRecord>>(
  RecordedFlightsBufferController.new,
);

/// Contrôleur pur de la simulation de vol et de scan (EF-20 à EF-83).
class FlightController extends Notifier<FlightState> {
  static const List<double> speedOptions = [0.5, 1.0, 2.0, 4.0];

  static const double _takeoffDurationS = 4.0;
  static const double _explorationDurationS = 8.0;
  static const double _scanningDurationS = 10.0;
  static const double _landingDurationS = 3.5;

  late FarmModel _farm;
  late DroneModel _drone;
  double _manualDx = 0.0;
  double _manualDy = 0.0;
  double _manualDAlt = 0.0;
  double _landStartX = 0.16;
  double _landStartY = 0.80;
  double _landStartHeight = 12.0;
  double _alertBannerTimer = 0.0;
  bool _recordSaved = false;

  @override
  FlightState build() {
    _farm = ref.watch(farmModelProvider).value ?? FarmModel.fallback;
    _drone = ref.watch(selectedDroneProvider);
    final startBattery = ref.watch(flightStartBatteryProvider);

    _recordSaved = false;
    _manualDx = 0;
    _manualDy = 0;
    _manualDAlt = 0;
    _alertBannerTimer = 0;

    return FlightState(
      flightId: generateUuidV4(),
      startedAt: DateTime.now(),
      batteryStart: startBattery,
      batteryPercent: startBattery.toDouble(),
      droneX: _farm.helipad.x,
      droneY: _farm.helipad.y,
      infoBubble:
          'Décollage · Mise en route des ${_drone.rotors} rotors',
    );
  }

  void setViewMode(FlightViewMode mode) {
    state = state.copyWith(viewMode: mode);
  }

  void cycleSpeed() {
    final idx = speedOptions.indexOf(state.speedMultiplier);
    final next = speedOptions[(idx + 1) % speedOptions.length];
    state = state.copyWith(speedMultiplier: next);
  }

  void adjustZoom(double delta) {
    final next = (state.zoom + delta).clamp(0.75, 2.4);
    state = state.copyWith(zoom: next);
  }

  void panScene(double dx, double dy) {
    state = state.copyWith(
      panOffsetX: (state.panOffsetX + dx).clamp(-120.0, 120.0),
      panOffsetY: (state.panOffsetY + dy).clamp(-100.0, 100.0),
    );
  }

  void setPaused(bool paused) {
    if (state.isPaused == paused) return;
    state = state.copyWith(isPaused: paused);
  }

  void toggleManualControl() {
    if (state.phase == FlightPhase.manual) {
      state = state.copyWith(
        phase: state.previousAutoPhase,
        infoBubble: 'Retour au pilote automatique',
      );
      _manualDx = 0;
      _manualDy = 0;
      _manualDAlt = 0;
      return;
    }

    if (!state.canFlyManually) return;

    state = state.copyWith(
      previousAutoPhase: state.phase,
      phase: FlightPhase.manual,
      infoBubble: 'Mode manuel · Utilisez les joysticks',
    );
  }

  void setManualDirection(double dx, double dy) {
    _manualDx = dx.clamp(-1.0, 1.0);
    _manualDy = dy.clamp(-1.0, 1.0);
  }

  void setManualAltitude(double dAlt) {
    _manualDAlt = dAlt.clamp(-1.0, 1.0);
  }

  void landNow({bool lowBattery = false}) {
    if (state.phase == FlightPhase.landing ||
        state.phase == FlightPhase.finished) {
      return;
    }

    _landStartX = state.droneX;
    _landStartY = state.droneY;
    _landStartHeight = state.heightM;

    state = state.copyWith(
      phase: FlightPhase.landing,
      phaseProgress: 0.0,
      autoLandLowBattery: lowBattery || state.autoLandLowBattery,
      infoBubble: lowBattery
          ? 'Batterie critique (10 %) · Atterrissage automatique'
          : 'Atterrissage automatique vers l\'héliport',
    );
  }

  /// Abandonne le vol après confirmation utilisateur (EF-27) et crée l'enregistrement.
  FlightRecord abandonFlight() {
    final record = _buildAndSaveRecord(FlightStatus.abandoned);
    state = state.copyWith(
      phase: FlightPhase.finished,
      heightM: 0.0,
      speedKmh: 0.0,
      completedRecord: record,
    );
    return record;
  }

  /// Avance la simulation de [rawDtSeconds] (multiplié par `speedMultiplier`).
  void advance(double rawDtSeconds) {
    if (state.isPaused || state.phase == FlightPhase.finished) return;

    final dt = (rawDtSeconds.clamp(0.0, 0.05)) * state.speedMultiplier;
    if (dt <= 0) return;

    // Batterie : ~1 point toutes les 2 secondes (§4.2, rythme démo)
    final nextBattery = (state.batteryPercent - dt * 0.5).clamp(0.0, 100.0);
    final nextDuration = state.durationSeconds + dt;
    final nextRec = state.viewMode == FlightViewMode.camera
        ? state.cameraRecSeconds + rawDtSeconds.clamp(0.0, 0.05)
        : state.cameraRecSeconds;
    final nextRotorAngle = state.rotorAngle + dt * 24.0;

    if (_alertBannerTimer > 0) {
      _alertBannerTimer = math.max(0.0, _alertBannerTimer - rawDtSeconds);
    }

    // Seuils batterie (EF-32)
    var warningShown = state.lowBatteryWarningShown;
    String? batteryBubble;
    if (!warningShown && nextBattery <= 20.0 && nextBattery > 10.0) {
      warningShown = true;
      batteryBubble = 'Batterie faible (20 %) · Pensez à atterrir';
    }
    if (nextBattery <= 10.0 && state.phase != FlightPhase.landing) {
      state = state.copyWith(
        batteryPercent: nextBattery,
        durationSeconds: nextDuration,
        cameraRecSeconds: nextRec,
        rotorAngle: nextRotorAngle,
        lowBatteryWarningShown: warningShown,
      );
      landNow(lowBattery: true);
      return;
    }

    switch (state.phase) {
      case FlightPhase.takeoff:
        final nextP = (state.phaseProgress + dt / _takeoffDurationS).clamp(0.0, 1.0);
        final h = 18.0 * _easeOut(nextP);
        if (nextP >= 1.0) {
          state = state.copyWith(
            phase: FlightPhase.exploration,
            phaseProgress: 0.0,
            heightM: 18.0,
            speedKmh: 9.0,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            lowBatteryWarningShown: warningShown,
            infoBubble:
                batteryBubble ?? 'Exploration de la ferme · Pilotez à tout moment',
          );
        } else {
          state = state.copyWith(
            phaseProgress: nextP,
            heightM: h,
            speedKmh: 0.0,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            lowBatteryWarningShown: warningShown,
            infoBubble: batteryBubble,
          );
        }

      case FlightPhase.exploration:
        final nextP =
            (state.phaseProgress + dt / _explorationDurationS).clamp(0.0, 1.0);
        final pos = _samplePolyline(_farm.explorationPath, nextP);
        final moveDist = _distance(state.droneX, state.droneY, pos.x, pos.y) * 260;
        final speed = _explorationSpeed(nextP);
        final height = 15.0 + math.sin(nextP * math.pi * 2) * 3.0;
        final tilt = (pos.x - state.droneX).clamp(-0.08, 0.08) * 3.2;

        if (nextP >= 1.0) {
          state = state.copyWith(
            phase: FlightPhase.scanning,
            phaseProgress: 0.0,
            droneX: pos.x,
            droneY: pos.y,
            droneTilt: 0.0,
            heightM: 12.0,
            speedKmh: 17.5,
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            lowBatteryWarningShown: warningShown,
            infoBubble:
                'Scan de North Wheat · Balayage thermique et multispectral à 12 m',
          );
        } else {
          state = state.copyWith(
            phaseProgress: nextP,
            droneX: pos.x,
            droneY: pos.y,
            droneTilt: tilt,
            heightM: height,
            speedKmh: speed,
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            lowBatteryWarningShown: warningShown,
            infoBubble: batteryBubble,
          );
        }

      case FlightPhase.scanning:
        final nextP =
            (state.phaseProgress + dt / _scanningDurationS).clamp(0.0, 1.0);
        final pos = _sampleScanLawnmower(_farm.primaryField, nextP);
        final moveDist = _distance(state.droneX, state.droneY, pos.x, pos.y) * 260;
        final tilt = (pos.x - state.droneX).clamp(-0.08, 0.08) * 2.5;

        // Ajoute un point à la traînée cyan
        final nextTrail = List<FarmPoint>.from(state.scanTrail);
        if (nextTrail.isEmpty ||
            _distance(nextTrail.last.x, nextTrail.last.y, pos.x, pos.y) > 0.018) {
          nextTrail.add(pos);
        }

        // Détection des anomalies sur la parcelle (EF-73, EF-74)
        final detected = List<FarmAnomaly>.from(state.detectedAnomalies);
        final records = List<DetectionRecord>.from(state.detections);
        String? banner = _alertBannerTimer > 0 ? state.alertBanner : null;

        for (final anom in _farm.anomalies) {
          final alreadyFound = detected.any((a) => a.id == anom.id);
          if (!alreadyFound &&
              _distance(pos.x, pos.y, anom.x, anom.y) <= anom.radius + 0.085) {
            detected.add(anom);
            records.add(
              DetectionRecord(
                id: generateUuidV4(),
                flightId: state.flightId,
                type: anom.type,
                fieldName: anom.fieldName,
                x: anom.x,
                y: anom.y,
                detectedAt: DateTime.now(),
              ),
            );
            banner = anom.label;
            _alertBannerTimer = 2.6;
          }
        }

        if (nextP >= 1.0) {
          state = state.copyWith(
            droneX: pos.x,
            droneY: pos.y,
            droneTilt: 0.0,
            heightM: 12.0,
            speedKmh: 17.0,
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            scanTrail: nextTrail,
            detectedAnomalies: detected,
            detections: records,
            alertBanner: banner,
            clearAlertBanner: banner == null,
            lowBatteryWarningShown: warningShown,
          );
          landNow();
        } else {
          state = state.copyWith(
            phaseProgress: nextP,
            droneX: pos.x,
            droneY: pos.y,
            droneTilt: tilt,
            heightM: 12.0,
            speedKmh: 17.0 + (nextP * 1.2).clamp(0.0, 1.0),
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
            scanTrail: nextTrail,
            detectedAnomalies: detected,
            detections: records,
            alertBanner: banner,
            clearAlertBanner: banner == null,
            lowBatteryWarningShown: warningShown,
            infoBubble: batteryBubble,
          );
        }

      case FlightPhase.manual:
        final nextX = (state.droneX + _manualDx * dt * 0.22).clamp(0.08, 0.92);
        final nextY = (state.droneY + _manualDy * dt * 0.22).clamp(0.10, 0.88);
        final nextH = (state.heightM + _manualDAlt * dt * 5.0).clamp(4.0, 24.0);
        final moveDist = _distance(state.droneX, state.droneY, nextX, nextY) * 260;
        final manualSpeed = math.sqrt(_manualDx * _manualDx + _manualDy * _manualDy) * 26.0;

        state = state.copyWith(
          droneX: nextX,
          droneY: nextY,
          droneTilt: _manualDx * 0.22,
          heightM: nextH,
          speedKmh: manualSpeed,
          distanceM: state.distanceM + moveDist,
          batteryPercent: nextBattery,
          durationSeconds: nextDuration,
          cameraRecSeconds: nextRec,
          rotorAngle: nextRotorAngle,
          lowBatteryWarningShown: warningShown,
          infoBubble: batteryBubble,
        );

      case FlightPhase.landing:
        final nextP =
            (state.phaseProgress + dt / _landingDurationS).clamp(0.0, 1.0);
        final eased = _easeOut(nextP);
        final nx = _landStartX + (_farm.helipad.x - _landStartX) * eased;
        final ny = _landStartY + (_farm.helipad.y - _landStartY) * eased;
        final nh = _landStartHeight * (1.0 - eased);
        final moveDist = _distance(state.droneX, state.droneY, nx, ny) * 260;

        if (nextP >= 1.0) {
          final finalStatus = state.autoLandLowBattery
              ? FlightStatus.landedLowBattery
              : FlightStatus.completed;
          final record = _buildAndSaveRecord(finalStatus);
          state = state.copyWith(
            phase: FlightPhase.finished,
            phaseProgress: 1.0,
            droneX: _farm.helipad.x,
            droneY: _farm.helipad.y,
            droneTilt: 0.0,
            heightM: 0.0,
            speedKmh: 0.0,
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            completedRecord: record,
          );
        } else {
          state = state.copyWith(
            phaseProgress: nextP,
            droneX: nx,
            droneY: ny,
            droneTilt: 0.0,
            heightM: nh,
            speedKmh: 10.0 * (1.0 - nextP),
            distanceM: state.distanceM + moveDist,
            batteryPercent: nextBattery,
            durationSeconds: nextDuration,
            cameraRecSeconds: nextRec,
            rotorAngle: nextRotorAngle,
          );
        }

      case FlightPhase.finished:
        break;
    }
  }

  FlightRecord _buildAndSaveRecord(FlightStatus status) {
    final existing = state.completedRecord;
    if (_recordSaved && existing != null) return existing;
    _recordSaved = true;

    final userId = ref.read(authControllerProvider).profile?.id ?? 'offline-guest';
    final record = FlightRecord(
      id: state.flightId,
      userId: userId,
      droneId: _drone.id,
      droneName: _drone.name,
      farmId: _farm.id,
      farmName: _farm.name,
      startedAt: state.startedAt,
      endedAt: DateTime.now(),
      durationS: state.durationSeconds.round(),
      distanceM: double.parse(state.distanceM.toStringAsFixed(1)),
      batteryStart: state.batteryStart,
      batteryEnd: state.batteryInt,
      status: status,
      detections: state.detections,
      scannedFields: [_farm.primaryField.name],
      pendingSync: true,
    );

    ref.read(recordedFlightsBufferProvider.notifier).addRecord(record);
    return record;
  }

  double _explorationSpeed(double p) {
    if (p < 0.25) return 9.0;
    if (p < 0.50) return 16.0;
    if (p < 0.75) return 18.0;
    return 27.0;
  }

  double _easeOut(double t) => 1.0 - (1.0 - t) * (1.0 - t);

  double _distance(double x1, double y1, double x2, double y2) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    return math.sqrt(dx * dx + dy * dy);
  }

  FarmPoint _samplePolyline(List<FarmPoint> pts, double t) {
    if (pts.isEmpty) return const FarmPoint(0.5, 0.5);
    if (pts.length == 1) return pts.first;
    final clamped = t.clamp(0.0, 1.0);
    final scaled = clamped * (pts.length - 1);
    final idx = scaled.floor().clamp(0, pts.length - 2);
    final local = scaled - idx;
    final a = pts[idx];
    final b = pts[idx + 1];
    return FarmPoint(a.x + (b.x - a.x) * local, a.y + (b.y - a.y) * local);
  }

  /// Balayage en bandes parallèles (aller-retour) sur North Wheat (EF-72).
  FarmPoint _sampleScanLawnmower(FarmField field, double t) {
    const lanes = 4;
    final clamped = t.clamp(0.0, 1.0);
    final scaled = clamped * lanes;
    final lane = scaled.floor().clamp(0, lanes - 1);
    final local = scaled - lane;
    final padX = field.width * 0.08;
    final left = field.x + padX;
    final right = field.x + field.width - padX;
    final x = lane.isEven ? left + (right - left) * local : right - (right - left) * local;
    final yFrac = (lane + 0.5) / lanes;
    final y = field.y + field.height * yFrac;
    return FarmPoint(x, y);
  }
}

final flightControllerProvider =
    NotifierProvider.autoDispose<FlightController, FlightState>(
  FlightController.new,
);
