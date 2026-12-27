import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/data/models/drone_model.dart';

void main() {
  group('DroneModel', () {
    test('fallbackCatalog contains 3 drones with 4, 6 and 8 rotors', () {
      expect(DroneModel.fallbackCatalog.length, 3);
      expect(
        DroneModel.fallbackCatalog.map((d) => d.rotors).toList(),
        [4, 6, 8],
      );
      expect(DroneModel.defaultDroneId, 'kestrel-h6');
    });

    test('estimatedMinutesForBattery matches §4.1 Condor X8 example', () {
      final condor = DroneModel.fallbackCatalog
          .firstWhere((d) => d.id == 'condor-x8');
      expect(condor.estimatedMinutesForBattery(100), 45);
      expect(condor.estimatedMinutesForBattery(64), 29);
      expect(condor.estimatedMinutesForBattery(0), 0);
    });

    test('fromJson and toJson preserve fields', () {
      final original = DroneModel.fallbackCatalog[1];
      final roundTrip = DroneModel.fromJson(original.toJson());
      expect(roundTrip.id, original.id);
      expect(roundTrip.name, original.name);
      expect(roundTrip.enduranceMin, original.enduranceMin);
      expect(roundTrip.speedKmh, original.speedKmh);
      expect(roundTrip.cameraMp, original.cameraMp);
      expect(roundTrip.rotors, original.rotors);
    });
  });
}
