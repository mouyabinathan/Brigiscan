import 'package:flutter_test/flutter_test.dart';

import 'package:brigi_plus_scan/core/config/supabase_config.dart';

void main() {
  group('SupabaseConfig.validate', () {
    test('rejects empty url or anonKey', () {
      expect(SupabaseConfig.validate(url: '', anonKey: 'abc'), isFalse);
      expect(
        SupabaseConfig.validate(url: 'https://demo.supabase.co', anonKey: ''),
        isFalse,
      );
    });

    test('rejects placeholder values from env.example.json', () {
      expect(
        SupabaseConfig.validate(
          url: 'https://VOTRE-PROJET.supabase.co',
          anonKey: 'anon-key',
        ),
        isFalse,
      );
      expect(
        SupabaseConfig.validate(
          url: 'https://demo.supabase.co',
          anonKey: 'VOTRE-CLE-PUBLIQUE-ANON',
        ),
        isFalse,
      );
    });

    test('rejects non-HTTPS URLs', () {
      expect(
        SupabaseConfig.validate(
          url: 'http://demo.supabase.co',
          anonKey: 'public-anon-key',
        ),
        isFalse,
      );
    });

    test('accepts valid HTTPS URL and public anon key', () {
      expect(
        SupabaseConfig.validate(
          url: 'https://demo.supabase.co',
          anonKey: 'public-anon-key-example',
        ),
        isTrue,
      );
    });
  });
}
