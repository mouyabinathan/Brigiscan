import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/constants/app_strings.dart';
import 'package:brigi_plus_scan/core/theme/app_theme.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/data/models/drone_model.dart';
import 'package:brigi_plus_scan/features/drone_selection/data/drone_repository.dart';
import 'package:brigi_plus_scan/features/preflight/presentation/preflight_screen.dart';

void main() {
  testWidgets('Preflight runs checks sequentially and supports charging to 100%',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          droneCatalogProvider.overrideWith(
            (ref) async => DroneModel.fallbackCatalog,
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            theme: AppTheme.light,
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: PreflightScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Démarre à 64 % avec Kestrel H6 (24 min estimées)
    expect(find.text('64 % · 24 min de vol'), findsOneWidget);
    expect(find.text(AppStrings.checkingButton), findsOneWidget);

    // Recharge à 100 % (T-03) -> 38 min de vol
    await tester.tap(find.text(AppStrings.chargeToFull));
    await tester.pump();
    expect(find.text('100 % · 38 min de vol'), findsOneWidget);

    // Avance tous les timers séquentiels (~4 s total)
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();

    expect(find.text(AppStrings.takeoffAction), findsOneWidget);
    expect(find.text('6 rotors tournent normalement'), findsOneWidget);
    expect(find.text('17 satellites verrouillés'), findsOneWidget);
  });
}
