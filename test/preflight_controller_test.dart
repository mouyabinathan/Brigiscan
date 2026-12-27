import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/data/models/drone_model.dart';
import 'package:brigi_plus_scan/features/drone_selection/data/drone_repository.dart';
import 'package:brigi_plus_scan/features/preflight/presentation/preflight_controller.dart';

void main() {
  ProviderContainer makeContainer() {
    return ProviderContainer(
      overrides: [
        droneCatalogProvider.overrideWith(
          (ref) async => DroneModel.fallbackCatalog,
        ),
      ],
    );
  }

  test('PreflightState reports allPassed only when all 3 checks pass', () {
    const partial = PreflightState(
      batteryPercent: 64,
      totalRotors: 6,
      batteryStatus: CheckStatus.passed,
      propellerStatus: CheckStatus.passed,
      gpsStatus: CheckStatus.running,
    );
    expect(partial.allPassed, isFalse);
    expect(partial.hasFailure, isFalse);

    const ready = PreflightState(
      batteryPercent: 100,
      totalRotors: 6,
      batteryStatus: CheckStatus.passed,
      propellerStatus: CheckStatus.passed,
      gpsStatus: CheckStatus.passed,
    );
    expect(ready.allPassed, isTrue);
  });

  test('PreflightController blocks takeoff when battery < 20% (EF-17)',
      () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final sub = container.listen(preflightControllerProvider, (_, _) {});
    addTearDown(sub.close);

    final controller = container.read(preflightControllerProvider.notifier);
    controller.startChecks(initialBattery: 15);

    await Future<void>.delayed(const Duration(milliseconds: 700));
    final state = container.read(preflightControllerProvider);

    expect(state.batteryStatus, CheckStatus.failed);
    expect(state.hasFailure, isTrue);
    expect(state.allPassed, isFalse);
  });

  test('chargeToFull sets battery to 100% and updates flight start battery',
      () {
    final container = makeContainer();
    addTearDown(container.dispose);

    final controller = container.read(preflightControllerProvider.notifier);
    controller.chargeToFull();

    expect(container.read(preflightControllerProvider).batteryPercent, 100);
    expect(container.read(flightStartBatteryProvider), 100);
  });
}
