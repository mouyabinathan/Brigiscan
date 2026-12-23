import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/placeholder_screen.dart';

/// Placeholder for Supabase authentication screen (EF-110 to EF-112).
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderScreen(
      icon: Icons.lock_outline_rounded,
      title: AppStrings.authTitle,
      subtitle: AppStrings.authSubtitle,
      primaryActionLabel: AppStrings.continueLabel,
      onPrimaryAction: () => context.go(AppRoutes.home),
    );
  }
}
