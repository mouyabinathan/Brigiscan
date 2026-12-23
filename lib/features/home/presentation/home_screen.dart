import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder Home screen with a temporary theme toggle to verify EF-85.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;

    return PlaceholderScreen(
      icon: Icons.agriculture_rounded,
      title: AppStrings.homeTitle,
      subtitle: AppStrings.homeSubtitle,
      primaryActionLabel: AppStrings.newFlight,
      onPrimaryAction: () => context.go(AppRoutes.droneSelection),
      actions: [
        IconButton(
          tooltip: AppStrings.myFlights,
          onPressed: () => context.go(AppRoutes.history),
          icon: const Icon(Icons.history_rounded),
        ),
        IconButton(
          tooltip: AppStrings.toggleTheme,
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggleLightDark(brightness),
          icon: Icon(
            brightness == Brightness.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
          ),
        ),
      ],
    );
  }
}
