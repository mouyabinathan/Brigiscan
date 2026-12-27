import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/theme/app_theme.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/data/models/drone_model.dart';
import 'package:brigi_plus_scan/data/models/farm_model.dart';
import 'package:brigi_plus_scan/features/drone_selection/data/drone_repository.dart';
import 'package:brigi_plus_scan/features/flight/data/farm_repository.dart';
import 'package:brigi_plus_scan/features/flight/presentation/flight_screen.dart';

void main() {
  testWidgets('FlightScreen switches to Camera view and shows REC viewfinder',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          farmModelProvider.overrideWith((ref) async => FarmModel.fallback),
          droneCatalogProvider.overrideWith(
            (ref) async => DroneModel.fallbackCatalog,
          ),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            theme: AppTheme.light,
            home: const FlightScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Suivi'), findsOneWidget);
    expect(find.text('Caméra'), findsOneWidget);
    expect(find.text('Carte'), findsOneWidget);

    await tester.tap(find.text('Caméra'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('REC '), findsOneWidget);
    expect(find.textContaining('THERMIQUE + MULTISPECTRAL'), findsOneWidget);
  });
}
