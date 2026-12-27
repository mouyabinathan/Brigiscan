import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/remote/supabase_service.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../splash/presentation/widgets/brigi_drone_logo.dart';

/// Écran d'accueil principal (EF-114) avec salutation, actions et état Supabase.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _checkingBackend = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(supabaseStatusProvider);
    if (current == SupabaseConnectionStatus.initialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkConnection();
      });
    }
  }

  Future<void> _checkConnection() async {
    if (_checkingBackend || !mounted) return;
    setState(() => _checkingBackend = true);
    await ref.read(supabaseStatusProvider.notifier).refresh();
    if (mounted) {
      setState(() => _checkingBackend = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final status = ref.watch(supabaseStatusProvider);
    final authState = ref.watch(authControllerProvider);
    final profile = authState.profile;
    final greetingName = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName
        : 'Pilote';

    final (statusLabel, statusColor, statusIcon) = switch (status) {
      SupabaseConnectionStatus.connected => (
          AppStrings.backendConnected,
          theme.colorScheme.primary,
          Icons.cloud_done_rounded,
        ),
      SupabaseConnectionStatus.initialized => (
          AppStrings.backendInitialized,
          AppColors.alertOrange,
          Icons.cloud_sync_rounded,
        ),
      SupabaseConnectionStatus.offlineOrPaused => (
          AppStrings.backendOffline,
          AppColors.alertRed,
          Icons.cloud_off_rounded,
        ),
      SupabaseConnectionStatus.unconfigured => (
          AppStrings.backendUnconfigured,
          theme.colorScheme.onSurfaceVariant,
          Icons.cloud_queue_rounded,
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.appName),
        actions: [
          IconButton(
            tooltip: AppStrings.toggleTheme,
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(theme.brightness),
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: AppStrings.profileTitle,
            onPressed: () => context.go(AppRoutes.profile),
            icon: CircleAvatar(
              radius: 15.r,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                profile?.initials ?? 'P',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bonjour, $greetingName !',
                style: theme.textTheme.headlineMedium,
              ),
              SizedBox(height: 6.h),
              Text(
                AppStrings.homeSubtitle,
                style: theme.textTheme.bodyMedium,
              ),
              SizedBox(height: 18.h),
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [AppColors.darkSurface, AppColors.darkSkyEnd]
                        : const [AppColors.mintLight, AppColors.skyBlue],
                  ),
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.appTagline,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            AppStrings.newFlightSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textPrimaryLight
                                      .withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    BrigiDroneLogo(
                      size: 88.r.clamp(72.0, 108.0),
                      rotorAngle: 0.4,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20.h),
              PrimaryButton(
                label: AppStrings.newFlight,
                onPressed: () => context.go(AppRoutes.droneSelection),
              ),
              SizedBox(height: 12.h),
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20.r),
                  onTap: () => context.go(AppRoutes.history),
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Row(
                      children: [
                        Container(
                          width: 48.r,
                          height: 48.r,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: theme.colorScheme.primary,
                            size: 24.r,
                          ),
                        ),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.myFlights,
                                style: theme.textTheme.titleMedium,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                AppStrings.myFlightsSubtitle,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20.r),
                  onTap: () => context.go(AppRoutes.profile),
                  child: Padding(
                    padding: EdgeInsets.all(16.w),
                    child: Row(
                      children: [
                        Container(
                          width: 48.r,
                          height: 48.r,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: theme.colorScheme.onSecondaryContainer,
                            size: 24.r,
                          ),
                        ),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.profileTitle,
                                style: theme.textTheme.titleMedium,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                profile?.role.frenchLabel ?? 'Étudiant',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(statusIcon, size: 18.r, color: statusColor),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (status != SupabaseConnectionStatus.unconfigured)
                      IconButton(
                        tooltip: AppStrings.retryConnection,
                        visualDensity: VisualDensity.compact,
                        onPressed: _checkingBackend ? null : _checkConnection,
                        icon: _checkingBackend
                            ? SizedBox(
                                width: 16.r,
                                height: 16.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(Icons.refresh_rounded, size: 18.r),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
