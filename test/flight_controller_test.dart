import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/data/models/drone_model.dart';
import 'package:brigi_plus_scan/data/models/farm_model.dart';
import 'package:brigi_plus_scan/data/models/flight_record.dart';
import 'package:brigi_plus_scan/features/drone_selection/data/drone_repository.dart';
import 'package:brigi_plus_scan/features/flight/data/farm_repository.dart';
import 'package:brigi_plus_scan/features/flight/domain/flight_state.dart';
import 'package:brigi_plus_scan/features/flight/presentation/flight_controller.dart';
import 'package:brigi_plus_scan/features/preflight/presentation/preflight_controller.dart';

void main() {
  ProviderContainer makeContainer({int startBattery = 64}) {
    final container = ProviderContainer(
      overrides: [
        farmModelProvider.overrideWith((ref) async => FarmModel.fallback),
        droneCatalogProvider.overrideWith(
          (ref) async => DroneModel.fallbackCatalog,
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(flightStartBatteryProvider.notifier).setBattery(startBattery);
    final sub = container.listen(flightControllerProvider, (_, _) {});
    addTearDown(sub.close);
    return container;
  }

  test('Full flight progresses Takeoff -> Exploration -> Scanning -> Landing -> Finished',
      () {
    final container = makeContainer();
    final ctrl = container.read(flightControllerProvider.notifier);

    // Pendant le décollage : Piloter désactivé (EF-35, T-04)
    expect(container.read(flightControllerProvider).phase, FlightPhase.takeoff);
    expect(container.read(flightControllerProvider).canFlyManually, isFalse);

    // Accélère à 4x et avance par pas de 50 ms
    ctrl.cycleSpeed(); // 2x
    ctrl.cycleSpeed(); // 4x

    for (var i = 0; i < 200; i++) {
      ctrl.advance(0.05);
      if (container.read(flightControllerProvider).phase == FlightPhase.finished) {
        break;
      }
    }

    final finalState = container.read(flightControllerProvider);
    expect(finalState.phase, FlightPhase.finished);
    expect(finalState.completedRecord, isNotNull);
    expect(finalState.completedRecord!.status, FlightStatus.completed);
    expect(finalState.detectedAnomalies, isNotEmpty);
    expect(container.read(recordedFlightsBufferProvider), hasLength(1));
  });

  test('Manual control works in exploration and returns to auto-pilot', () {
    final container = makeContainer();
    final ctrl = container.read(flightControllerProvider.notifier);

    // Avance jusqu'en exploration (> 4 s)
    for (var i = 0; i < 90; i++) {
      ctrl.advance(0.05);
    }

    expect(container.read(flightControllerProvider).phase, FlightPhase.exploration);
    expect(container.read(flightControllerProvider).canFlyManually, isTrue);

    ctrl.toggleManualControl();
    expect(container.read(flightControllerProvider).phase, FlightPhase.manual);

    ctrl.toggleManualControl();
    expect(container.read(flightControllerProvider).phase, FlightPhase.exploration);
  });

  test('Auto-landing triggers when battery drops to <= 10% (EF-32)', () {
    final container = makeContainer(startBattery: 11);
    final ctrl = container.read(flightControllerProvider.notifier);

    for (var i = 0; i < 60; i++) {
      ctrl.advance(0.05);
    }

    final state = container.read(flightControllerProvider);
    expect(state.autoLandLowBattery, isTrue);
    expect(
      state.phase == FlightPhase.landing || state.phase == FlightPhase.finished,
      isTrue,
    );
  });
}
