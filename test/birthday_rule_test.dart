import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/features/birthday/domain/birthday_rule.dart';

void main() {
  group('shouldShowBirthday', () {
    test('returns true on December 30, 2026', () {
      expect(shouldShowBirthday(DateTime(2026, 12, 30)), isTrue);
    });

    test('returns true on December 30 in future years', () {
      expect(shouldShowBirthday(DateTime(2027, 12, 30)), isTrue);
      expect(shouldShowBirthday(DateTime(2030, 12, 30)), isTrue);
    });

    test('returns false on other dates when forceShow is false', () {
      expect(shouldShowBirthday(DateTime(2026, 12, 23)), isFalse);
      expect(shouldShowBirthday(DateTime(2026, 12, 29)), isFalse);
      expect(shouldShowBirthday(DateTime(2026, 12, 31)), isFalse);
    });

    test('returns true on any date when forceShow is true', () {
      expect(
        shouldShowBirthday(DateTime(2026, 12, 23), forceShow: true),
        isTrue,
      );
      expect(
        shouldShowBirthday(
          DateTime(2026, 12, 23),
          enabled: false,
          forceShow: true,
        ),
        isTrue,
      );
    });

    test('returns false when disabled and forceShow is false', () {
      expect(
        shouldShowBirthday(DateTime(2026, 12, 30), enabled: false),
        isFalse,
      );
    });
  });
}
