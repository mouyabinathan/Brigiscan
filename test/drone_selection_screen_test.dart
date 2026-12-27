import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/theme/app_theme.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/data/models/drone_model.dart';
import 'package:brigi_plus_scan/features/drone_selection/data/drone_repository.dart';
import 'package:brigi_plus_scan/features/drone_selection/presentation/drone_selection_screen.dart';

void main() {
  testWidgets('DroneSelection preselects Kestrel H6 and switches to Condor X8',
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
              child: DroneSelectionScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Kestrel H6 présélectionné (EF-06)
    expect(find.text('38 min de vol'), findsOneWidget);
    expect(find.text('64 km/h'), findsOneWidget);
    expect(find.text('48 MP'), findsOneWidget);

    // Bascule vers Condor X8 (EF-04, T-01)
    await tester.ensureVisible(find.text('Condor X8'));
    await tester.tap(find.text('Condor X8'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('45 min de vol'), findsOneWidget);
    expect(find.text('50 km/h'), findsOneWidget);
    expect(find.text('61 MP'), findsOneWidget);
  });
}
