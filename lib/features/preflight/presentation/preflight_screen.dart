import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for sequential pre-flight check screen (EF-10 to EF-17).
class PreflightScreen extends StatelessWidget {
  const PreflightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.fact_check_outlined,
      title: AppStrings.preflightTitle,
      subtitle: AppStrings.preflightSubtitle,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () => context.go(AppRoutes.flight),
    );
  }
}
