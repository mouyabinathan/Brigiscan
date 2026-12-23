import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for the annual December 30 birthday announcement (§3.10).
class BirthdayScreen extends StatelessWidget {
  const BirthdayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.celebration_rounded,
      title: AppStrings.birthdayTitle,
      subtitle: AppStrings.birthdayRecipient,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () => context.go(AppRoutes.auth),
    );
  }
}
