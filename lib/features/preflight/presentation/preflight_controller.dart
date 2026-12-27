import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../drone_selection/presentation/drone_selection_controller.dart';

/// Statut d'une ligne de vérification avant vol (EF-12 à EF-17).
enum CheckStatus { waiting, running, passed, failed }

/// Seuils paramétrables du contrôle avant vol (EF-17).
abstract final class PreflightThresholds {
  static const int minBatteryPercent = 20;
  static const int minGpsSatellites = 6;
  static const int defaultStartBattery = 64;
}

/// Niveau de batterie de départ transmis à l'écran de vol (EF-32, §4.2).
class FlightStartBatteryController extends Notifier<int> {
  @override
  int build() => PreflightThresholds.defaultStartBattery;

  void setBattery(int percent) {
    state = percent.clamp(0, 100);
  }
}

final flightStartBatteryProvider =
    NotifierProvider<FlightStartBatteryController, int>(
  FlightStartBatteryController.new,
);

/// État complet du contrôle avant vol séquentiel.
class PreflightState {
  const PreflightState({
    required this.batteryPercent,
    required this.totalRotors,
    this.batteryStatus = CheckStatus.waiting,
    this.propellerStatus = CheckStatus.waiting,
    this.currentRotor = 0,
    this.gpsStatus = CheckStatus.waiting,
    this.satellites = 0,
    this.signalBars = 0,
    this.failureMessage,
  });

  final int batteryPercent;
  final int totalRotors;
  final CheckStatus batteryStatus;
  final CheckStatus propellerStatus;
  final int currentRotor;
  final CheckStatus gpsStatus;
  final int satellites;
  final int signalBars;
  final String? failureMessage;

  bool get allPassed =>
      batteryStatus == CheckStatus.passed &&
      propellerStatus == CheckStatus.passed &&
      gpsStatus == CheckStatus.passed;

  bool get hasFailure =>
      batteryStatus == CheckStatus.failed ||
      propellerStatus == CheckStatus.failed ||
      gpsStatus == CheckStatus.failed;

  bool get isRunning => !allPassed && !hasFailure;

  PreflightState copyWith({
    int? batteryPercent,
    int? totalRotors,
    CheckStatus? batteryStatus,
    CheckStatus? propellerStatus,
    int? currentRotor,
    CheckStatus? gpsStatus,
    int? satellites,
    int? signalBars,
    String? failureMessage,
    bool clearFailure = false,
  }) {
    return PreflightState(
      batteryPercent: batteryPercent ?? this.batteryPercent,
      totalRotors: totalRotors ?? this.totalRotors,
      batteryStatus: batteryStatus ?? this.batteryStatus,
      propellerStatus: propellerStatus ?? this.propellerStatus,
      currentRotor: currentRotor ?? this.currentRotor,
      gpsStatus: gpsStatus ?? this.gpsStatus,
      satellites: satellites ?? this.satellites,
      signalBars: signalBars ?? this.signalBars,
      failureMessage:
          clearFailure ? null : (failureMessage ?? this.failureMessage),
    );
  }
}

/// Contrôleur séquentiel des vérifications Batterie → Hélices → GPS (EF-12 à EF-17).
class PreflightController extends Notifier<PreflightState> {
  Timer? _timer;
  int _runToken = 0;

  @override
  PreflightState build() {
    final drone = ref.watch(selectedDroneProvider);
    ref.onDispose(_cancelTimer);

    final initial = PreflightState(
      batteryPercent: PreflightThresholds.defaultStartBattery,
      totalRotors: drone.rotors,
    );

    // Lance automatiquement les vérifications après la première frame.
    Future.microtask(() {
      if (ref.mounted) {
        startChecks();
      }
    });

    return initial;
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Recharge immédiatement la batterie à 100 % (EF-13, T-03).
  void chargeToFull() {
    state = state.copyWith(batteryPercent: 100);
    ref.read(flightStartBatteryProvider.notifier).setBattery(100);

    // Si la batterie était en échec, relance proprement les vérifications.
    if (state.batteryStatus == CheckStatus.failed) {
      startChecks(initialBattery: 100);
    }
  }

  /// Démarre ou relance la séquence complète de vérifications (EF-17).
  void startChecks({int? initialBattery, int? simulatedSatellites}) {
    _cancelTimer();
    final token = ++_runToken;
    final battery = (initialBattery ?? state.batteryPercent).clamp(0, 100);
    ref.read(flightStartBatteryProvider.notifier).setBattery(battery);

    state = PreflightState(
      batteryPercent: battery,
      totalRotors: state.totalRotors,
      batteryStatus: CheckStatus.running,
    );

    // Étape 1 : Batterie (600 ms)
    _timer = Timer(const Duration(milliseconds: 600), () {
      if (!_isActive(token)) return;
      if (state.batteryPercent < PreflightThresholds.minBatteryPercent) {
        state = state.copyWith(
          batteryStatus: CheckStatus.failed,
          failureMessage: 'Batterie trop faible (< 20 %).',
        );
        return;
      }
      state = state.copyWith(
        batteryStatus: CheckStatus.passed,
        propellerStatus: CheckStatus.running,
        currentRotor: 1,
      );
      _stepRotor(token, simulatedSatellites: simulatedSatellites);
    });
  }

  void _stepRotor(int token, {int? simulatedSatellites}) {
    _timer = Timer(const Duration(milliseconds: 320), () {
      if (!_isActive(token)) return;

      if (state.currentRotor < state.totalRotors) {
        state = state.copyWith(currentRotor: state.currentRotor + 1);
        _stepRotor(token, simulatedSatellites: simulatedSatellites);
        return;
      }

      // Étape 2 terminée -> démarrer la recherche GPS
      state = state.copyWith(
        propellerStatus: CheckStatus.passed,
        gpsStatus: CheckStatus.running,
        satellites: 8,
        signalBars: 2,
      );
      _stepGps(token, 1, simulatedSatellites: simulatedSatellites);
    });
  }

  void _stepGps(int token, int stage, {int? simulatedSatellites}) {
    _timer = Timer(const Duration(milliseconds: 450), () {
      if (!_isActive(token)) return;

      if (stage == 1) {
        state = state.copyWith(
          satellites: simulatedSatellites ?? 12,
          signalBars: 3,
        );
        _stepGps(token, 2, simulatedSatellites: simulatedSatellites);
        return;
      }

      if (stage == 2) {
        final finalSats = simulatedSatellites ?? 17;
        if (finalSats < PreflightThresholds.minGpsSatellites) {
          state = state.copyWith(
            gpsStatus: CheckStatus.failed,
            satellites: finalSats,
            signalBars: 1,
            failureMessage: 'Signal GPS insuffisant (< 6 satellites).',
          );
          return;
        }
        state = state.copyWith(
          gpsStatus: CheckStatus.passed,
          satellites: finalSats,
          signalBars: 4,
          clearFailure: true,
        );
      }
    });
  }

  bool _isActive(int token) => ref.mounted && token == _runToken;
}

final preflightControllerProvider =
    NotifierProvider.autoDispose<PreflightController, PreflightState>(
  PreflightController.new,
);
