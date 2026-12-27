import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/domain/auth_validators.dart';
import '../../auth/presentation/auth_controller.dart';

/// Écran de profil utilisateur (EF-113) : nom affiché, rôle, thème, déconnexion.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final initialName =
        ref.read(authControllerProvider).profile?.displayName ?? '';
    _nameController = TextEditingController(text: initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();

    final ok = await ref
        .read(authControllerProvider.notifier)
        .updateDisplayName(_nameController.text);

    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    final message = ok ? state.infoMessage : state.errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) {
      context.go(AppRoutes.auth);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);
    final profile = authState.profile;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: AppStrings.back,
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(AppStrings.profileTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 42.r,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    profile?.initials ?? 'P',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              if (profile?.email != null) ...[
                Text(
                  profile!.email!,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8.h),
              ],
              Center(
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    '${AppStrings.roleLabel} : ${profile?.role.frenchLabel ?? 'Étudiant'}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (authState.isOfflineGuest) ...[
                SizedBox(height: 12.h),
                Text(
                  AppStrings.offlineProfileNote,
                  style: theme.textTheme.labelSmall,
                  textAlign: TextAlign.center,
                ),
              ] else if (profile?.isTeacherOrAdmin ?? false) ...[
                SizedBox(height: 12.h),
                Text(
                  AppStrings.teacherReadOnlyNote,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              SizedBox(height: 22.h),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(18.w),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: AppStrings.displayNameLabel,
                            prefixIcon:
                                const Icon(Icons.person_outline_rounded),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          validator: AuthValidators.validateDisplayName,
                        ),
                        SizedBox(height: 14.h),
                        PrimaryButton(
                          label: AppStrings.save,
                          showArrow: false,
                          isLoading: authState.isLoading,
                          onPressed: _saveName,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Card(
                child: SwitchListTile(
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(AppStrings.darkModeLabel),
                  subtitle: const Text(AppStrings.appearanceLabel),
                  value: isDark,
                  onChanged: (value) {
                    ref
                        .read(themeModeProvider.notifier)
                        .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
                  },
                ),
              ),
              SizedBox(height: 12.h),
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.celebration_rounded,
                    color: theme.colorScheme.secondary,
                  ),
                  title: const Text(AppStrings.previewBirthday),
                  subtitle: const Text(AppStrings.previewBirthdaySubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go(AppRoutes.birthday),
                ),
              ),
              SizedBox(height: 20.h),
              SizedBox(
                height: 52.h.clamp(48.0, 60.0),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.alertRed,
                    backgroundColor: isDark
                        ? AppColors.darkSurface
                        : AppColors.roseLight.withValues(alpha: 0.6),
                    side: BorderSide(
                      color: AppColors.alertRed.withValues(alpha: 0.35),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                  onPressed: authState.isLoading ? null : _signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(AppStrings.signOutAction),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
