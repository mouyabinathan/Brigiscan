import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';
import '../../auth/presentation/auth_controller.dart';

/// Placeholder for the annual December 30 birthday announcement (§3.10).
class BirthdayScreen extends ConsumerWidget {
  const BirthdayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(authControllerProvider).isAuthenticated;

    return PlaceholderScreen(
      icon: Icons.celebration_rounded,
      title: AppStrings.birthdayTitle,
      subtitle: AppStrings.birthdayRecipient,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () =>
          context.go(isAuthenticated ? AppRoutes.home : AppRoutes.auth),
    );
  }
}
