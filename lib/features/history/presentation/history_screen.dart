import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for flight history & PDF report screen (EF-120 to EF-125).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.history_rounded,
      title: AppStrings.historyTitle,
      subtitle: AppStrings.historySubtitle,
      primaryActionLabel: AppStrings.back,
      onPrimaryAction: () => context.go(AppRoutes.home),
    );
  }
}
