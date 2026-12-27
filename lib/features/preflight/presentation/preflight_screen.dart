import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/drone_preview_canvas.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/step_progress_dots.dart';
import '../../drone_selection/presentation/drone_selection_controller.dart';
import 'preflight_controller.dart';

/// Écran « Contrôle avant vol » (EF-10 à EF-17).
class PreflightScreen extends ConsumerStatefulWidget {
  const PreflightScreen({super.key});

  @override
  ConsumerState<PreflightScreen> createState() => _PreflightScreenState();
}

class _PreflightScreenState extends ConsumerState<PreflightScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _rotorController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rotorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _rotorController.stop(canceled: false);
    } else if (state == AppLifecycleState.resumed) {
      _rotorController.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rotorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final drone = ref.watch(selectedDroneProvider);
    final state = ref.watch(preflightControllerProvider);
    final controller = ref.read(preflightControllerProvider.notifier);

    final estimatedMin = drone.estimatedMinutesForBattery(state.batteryPercent);
    final rotorsSpinning = state.propellerStatus == CheckStatus.running;

    final batterySubtitle =
        '${state.batteryPercent} % · $estimatedMin ${AppStrings.flightUnit}';

    final propellersSubtitle = switch (state.propellerStatus) {
      CheckStatus.waiting => AppStrings.waitingLabel,
      CheckStatus.running =>
        'Test du rotor ${state.currentRotor} / ${state.totalRotors}',
      CheckStatus.passed =>
        '${state.totalRotors} rotors tournent normalement',
      CheckStatus.failed => 'Vérification des rotors échouée',
    };

    final gpsSubtitle = switch (state.gpsStatus) {
      CheckStatus.waiting => AppStrings.waitingLabel,
      CheckStatus.running => 'Recherche… ${state.satellites} satellites',
      CheckStatus.passed => '${state.satellites} satellites verrouillés',
      CheckStatus.failed => 'Moins de 6 satellites détectés',
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: AppStrings.back,
          onPressed: () => context.go(AppRoutes.droneSelection),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          children: [
            const Text(AppStrings.preflightTitle),
            Text(
              drone.name,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(18.h),
          child: Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: const StepProgressDots(currentStep: 2, totalSteps: 4),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drone au repos sur l'héliport (EF-11)
              Center(
                child: AnimatedBuilder(
                  animation: _rotorController,
                  builder: (context, _) {
                    final angle = rotorsSpinning && !reduceMotion
                        ? _rotorController.value * 25.0
                        : 0.2;
                    return DronePreviewCanvas(
                      rotors: drone.rotors,
                      rotorAngle: angle,
                      helipadMode: true,
                      rotorsSpinning: rotorsSpinning,
                      size: 214.r.clamp(170.0, 236.0),
                      isDark: isDark,
                    );
                  },
                ),
              ),

              SizedBox(height: 16.h),

              // Panneau blanc arrondi des 3 vérifications (EF-12)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    children: [
                      _CheckRow(
                        icon: Icons.battery_charging_full_rounded,
                        title: AppStrings.batteryLabel,
                        subtitle: batterySubtitle,
                        status: state.batteryStatus,
                        trailingExtra: state.batteryPercent < 100
                            ? TextButton(
                                onPressed: controller.chargeToFull,
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                                ),
                                child: const Text(AppStrings.chargeToFull),
                              )
                            : null,
                      ),
                      Divider(height: 22.h, color: theme.colorScheme.outlineVariant),
                      _CheckRow(
                        icon: Icons.toys_rounded,
                        title: AppStrings.propellersLabel,
                        subtitle: propellersSubtitle,
                        status: state.propellerStatus,
                      ),
                      Divider(height: 22.h, color: theme.colorScheme.outlineVariant),
                      _CheckRow(
                        icon: Icons.gps_fixed_rounded,
                        title: AppStrings.gpsLabel,
                        subtitle: gpsSubtitle,
                        status: state.gpsStatus,
                        trailingExtra: state.gpsStatus == CheckStatus.running ||
                                state.gpsStatus == CheckStatus.passed
                            ? _SignalBars(bars: state.signalBars)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 18.h),

              // Consigne d'état / échec (EF-16, EF-17)
              Text(
                state.hasFailure
                    ? (state.failureMessage ?? AppStrings.lowBatteryError)
                    : (state.allPassed
                        ? AppStrings.checksPassed
                        : AppStrings.runningChecks),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: state.hasFailure
                      ? AppColors.alertRed
                      : (state.allPassed
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: 12.h),

              // Bouton principal désactivé pendant les checks, actif à la fin (EF-16)
              PrimaryButton(
                label: state.allPassed
                    ? AppStrings.takeoffAction
                    : (state.hasFailure
                        ? AppStrings.retryChecks
                        : AppStrings.checkingButton),
                showArrow: state.allPassed,
                onPressed: state.allPassed
                    ? () {
                        ref
                            .read(flightStartBatteryProvider.notifier)
                            .setBattery(state.batteryPercent);
                        context.go(AppRoutes.flight);
                      }
                    : (state.hasFailure ? () => controller.startChecks() : null),
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    this.trailingExtra,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final CheckStatus status;
  final Widget? trailingExtra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final iconBg = switch (status) {
      CheckStatus.passed => theme.colorScheme.primaryContainer,
      CheckStatus.failed => theme.colorScheme.errorContainer,
      _ => theme.colorScheme.surfaceContainer,
    };

    final iconFg = switch (status) {
      CheckStatus.passed => theme.colorScheme.primary,
      CheckStatus.failed => AppColors.alertRed,
      _ => theme.colorScheme.onSurfaceVariant,
    };

    return Row(
      children: [
        Container(
          width: 42.r,
          height: 42.r,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(icon, size: 22.r, color: iconFg),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13.sp),
              ),
            ],
          ),
        ),
        if (trailingExtra != null) ...[
          trailingExtra!,
          SizedBox(width: 6.w),
        ],
        _StatusIndicator(status: status),
      ],
    );
  }
}

class _StatusIndicator extends StatelessWidget {
  const _StatusIndicator({required this.status});

  final CheckStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: child,
        );
      },
      child: switch (status) {
        CheckStatus.waiting => Icon(
            Icons.radio_button_unchecked_rounded,
            key: const ValueKey('waiting'),
            size: 22.r,
            color: theme.colorScheme.outline,
          ),
        CheckStatus.running => SizedBox(
            key: const ValueKey('running'),
            width: 20.r,
            height: 20.r,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: theme.colorScheme.primary,
            ),
          ),
        CheckStatus.passed => Icon(
            Icons.check_circle_rounded,
            key: const ValueKey('passed'),
            size: 24.r,
            color: theme.colorScheme.primary,
          ),
        CheckStatus.failed => Icon(
            Icons.error_rounded,
            key: const ValueKey('failed'),
            size: 24.r,
            color: AppColors.alertRed,
          ),
      },
    );
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.bars});

  final int bars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (index) {
        final active = index < bars;
        return Container(
          width: 4.w,
          height: (6 + index * 4).h,
          margin: EdgeInsets.only(left: 2.w),
          decoration: BoxDecoration(
            color: active
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(2.r),
          ),
        );
      }),
    );
  }
}
