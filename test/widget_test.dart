import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/constants/app_strings.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/main.dart';

void main() {
  testWidgets('App starts on Splash route', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const BrigiPlusScanApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsWidgets);
    expect(find.text(AppStrings.splashSubtitle), findsOneWidget);
  });
}
