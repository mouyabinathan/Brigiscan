import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:brigi_plus_scan/core/constants/app_strings.dart';
import 'package:brigi_plus_scan/core/theme/app_theme.dart';
import 'package:brigi_plus_scan/core/theme/theme_controller.dart';
import 'package:brigi_plus_scan/data/models/announcement.dart';
import 'package:brigi_plus_scan/features/birthday/data/announcement_repository.dart';
import 'package:brigi_plus_scan/features/birthday/domain/birthday_rule.dart';
import 'package:brigi_plus_scan/features/birthday/presentation/birthday_screen.dart';

void main() {
  testWidgets('BirthdayScreen shows calm version when reduce animations is on',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentDateProvider.overrideWithValue(() => DateTime(2026, 12, 30)),
          announcementProvider.overrideWith((ref) async => Announcement.fallback),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            theme: AppTheme.light,
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: BirthdayScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Joyeux anniversaire !'), findsOneWidget);
    expect(find.text('Monsieur Gaëtan MVIBUNDULU'), findsOneWidget);
    expect(find.text('30 décembre 2026'), findsOneWidget);
    expect(find.text(AppStrings.skip), findsOneWidget);
    expect(find.text(AppStrings.continueLabel), findsOneWidget);
  });
}
