import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/data/models/announcement.dart';

void main() {
  group('Announcement', () {
    test('fallback contains exact required text with trema and no age', () {
      expect(Announcement.fallback.title, 'Joyeux anniversaire !');
      expect(Announcement.fallback.name, 'Monsieur Gaëtan MVIBUNDULU');
      expect(Announcement.fallback.month, 12);
      expect(Announcement.fallback.day, 30);
      expect(Announcement.fallback.maxParticles, lessThanOrEqualTo(150));
    });

    test('formatFrenchDate updates dynamically with current year', () {
      expect(
        Announcement.fallback.formatFrenchDate(DateTime(2026, 12, 30)),
        '30 décembre 2026',
      );
      expect(
        Announcement.fallback.formatFrenchDate(DateTime(2027, 12, 30)),
        '30 décembre 2027',
      );
    });

    test('fromJson clamps maxParticles to 150 (EF-98)', () {
      final parsed = Announcement.fromJson({
        'id': 'custom',
        'title': 'Bon anniversaire !',
        'name': 'Monsieur Gaëtan MVIBUNDULU',
        'message': 'Message test',
        'month': 12,
        'day': 30,
        'enabled': true,
        'maxParticles': 500,
      });

      expect(parsed.maxParticles, 150);
      expect(parsed.title, 'Bon anniversaire !');
    });
  });
}
