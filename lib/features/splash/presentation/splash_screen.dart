import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Temporary Splash screen placeholder (implemented in Step 3 — EF-84).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.flight_takeoff_rounded,
      title: AppStrings.appName,
      subtitle: AppStrings.splashSubtitle,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () => context.go(AppRoutes.home),
    );
  }
}
