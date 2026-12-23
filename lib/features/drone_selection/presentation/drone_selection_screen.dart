import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for drone selection screen (EF-01 to EF-08).
class DroneSelectionScreen extends StatelessWidget {
  const DroneSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.airplanemode_active_rounded,
      title: AppStrings.chooseDroneTitle,
      subtitle: AppStrings.chooseDroneSubtitle,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () => context.go(AppRoutes.preflight),
    );
  }
}
