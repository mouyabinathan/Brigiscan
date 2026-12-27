import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/constants/app_strings.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/data/models/announcement.dart';
import 'package:brigi_plus_scan/features/birthday/data/announcement_repository.dart';
import 'package:brigi_plus_scan/features/birthday/domain/birthday_rule.dart';
import 'package:brigi_plus_scan/features/splash/presentation/splash_screen.dart';
import 'package:brigi_plus_scan/main.dart';

void main() {
  Future<void> pumpAppWithDate(WidgetTester tester, DateTime date) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentDateProvider.overrideWithValue(() => date),
          announcementProvider.overrideWith((ref) async => Announcement.fallback),
        ],
        child: const BrigiPlusScanApp(),
      ),
    );
  }

  testWidgets('Splash navigates to Auth on normal day when signed out',
      (WidgetTester tester) async {
    await pumpAppWithDate(tester, DateTime(2026, 12, 23));

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.appTagline), findsOneWidget);
    expect(find.text(AppStrings.splashSubtitle), findsOneWidget);

    await tester.pump(SplashScreen.displayDuration);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.signInAction), findsOneWidget);
    expect(find.text(AppStrings.continueOffline), findsOneWidget);
  });

  testWidgets('User can continue offline from Auth to Home',
      (WidgetTester tester) async {
    await pumpAppWithDate(tester, DateTime(2026, 12, 23));

    await tester.pump(SplashScreen.displayDuration);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.continueOffline));
    await tester.tap(find.text(AppStrings.continueOffline));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.newFlight), findsOneWidget);
    expect(find.text(AppStrings.myFlights), findsOneWidget);
  });

  testWidgets('Splash navigates to Birthday on December 30',
      (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpAppWithDate(tester, DateTime(2026, 12, 30));

      await tester.pump(SplashScreen.displayDuration);
      await tester.pump();
      // Avance la chronologie par pas de 50 ms (le Ticker borne chaque delta à 50 ms).
      for (var i = 0; i < 140; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.text('30 décembre 2026'), findsOneWidget);
      expect(find.bySemanticsLabel(AppStrings.birthdayTitle), findsOneWidget);
      expect(
        find.bySemanticsLabel(AppStrings.birthdayRecipient),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }
  });
}
