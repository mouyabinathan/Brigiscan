import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for 2.5D flight & scanning screen (EF-20 to EF-82).
class FlightScreen extends StatelessWidget {
  const FlightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.radar_rounded,
      title: AppStrings.flightTitle,
      subtitle: AppStrings.flightSubtitle,
      primaryActionLabel: AppStrings.back,
      onPrimaryAction: () => context.go(AppRoutes.home),
    );
  }
}
