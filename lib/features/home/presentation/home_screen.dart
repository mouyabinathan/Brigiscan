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

/// Écran d'accueil temporaire avec test de thème (EF-85) et d'état Supabase (EB-10).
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
    // Vérification ponctuelle si Supabase a été initialisé au démarrage.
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
    final brightness = theme.brightness;
    final status = ref.watch(supabaseStatusProvider);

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
        title: const Text(AppStrings.homeTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.myFlights,
            onPressed: () => context.go(AppRoutes.history),
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: AppStrings.toggleTheme,
            onPressed: () => ref
                .read(themeModeProvider.notifier)
                .toggleLightDark(brightness),
            icon: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 88.r,
                height: 88.r,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.agriculture_rounded,
                  size: 40.r,
                  color: theme.colorScheme.primary,
                ),
              ),
              SizedBox(height: 24.h),
              Text(
                AppStrings.homeTitle,
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10.h),
              Text(
                AppStrings.homeSubtitle,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 18.r, color: statusColor),
                    SizedBox(width: 8.w),
                    Flexible(
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (status != SupabaseConnectionStatus.unconfigured) ...[
                      SizedBox(width: 6.w),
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
                  ],
                ),
              ),
              const Spacer(),
              PrimaryButton(
                label: AppStrings.newFlight,
                onPressed: () => context.go(AppRoutes.droneSelection),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
