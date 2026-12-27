import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/features/auth/domain/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('validateEmail accepts valid addresses and rejects invalid ones', () {
      expect(AuthValidators.validateEmail('nathan@eces.cg'), isNull);
      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('invalid-email'), isNotNull);
      expect(AuthValidators.validateEmail('a@b'), isNotNull);
    });

    test('validatePassword requires at least 8 characters (EF-110)', () {
      expect(AuthValidators.validatePassword(''), isNotNull);
      expect(AuthValidators.validatePassword('1234567'), isNotNull);
      expect(AuthValidators.validatePassword('12345678'), isNull);
    });

    test('validateDisplayName checks minimum length', () {
      expect(AuthValidators.validateDisplayName(''), isNotNull);
      expect(AuthValidators.validateDisplayName('N'), isNotNull);
      expect(AuthValidators.validateDisplayName('Nathan'), isNull);
    });

    test('mapErrorToFrench translates common Supabase auth errors', () {
      expect(
        AuthValidators.mapErrorToFrench('Invalid login credentials'),
        contains('incorrect'),
      );
      expect(
        AuthValidators.mapErrorToFrench('User already registered'),
        contains('existe déjà'),
      );
      expect(
        AuthValidators.mapErrorToFrench('SocketException: Failed host lookup'),
        contains('hors ligne'),
      );
    });
  });
}
