import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/drone_preview_canvas.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/step_progress_dots.dart';
import '../../../data/models/drone_model.dart';
import '../data/drone_repository.dart';
import 'drone_selection_controller.dart';
import 'widgets/drone_card.dart';

/// Écran « Choisissez votre drone » (EF-01 à EF-08).
class DroneSelectionScreen extends ConsumerStatefulWidget {
  const DroneSelectionScreen({super.key});

  @override
  ConsumerState<DroneSelectionScreen> createState() =>
      _DroneSelectionScreenState();
}

class _DroneSelectionScreenState extends ConsumerState<DroneSelectionScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _idleController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _idleController.stop(canceled: false);
    } else if (state == AppLifecycleState.resumed) {
      _idleController.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final catalogAsync = ref.watch(droneCatalogProvider);
    final catalog = catalogAsync.value ?? DroneModel.fallbackCatalog;
    final selectedDrone = ref.watch(selectedDroneProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: AppStrings.closeLabel,
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.close_rounded),
        ),
        title: const Text(AppStrings.chooseDroneTitle),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(18.h),
          child: Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: const StepProgressDots(currentStep: 1, totalSteps: 4),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Aperçu central 2,5D avec transition fluide ~400 ms (EF-02, EF-04)
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: KeyedSubtree(
                    key: ValueKey(selectedDrone.id),
                    child: AnimatedBuilder(
                      animation: _idleController,
                      builder: (context, _) {
                        final t = _idleController.value;
                        final hover =
                            reduceMotion ? 0.0 : math.sin(t * math.pi * 2) * 5.0;
                        final rotorAngle =
                            reduceMotion ? 0.25 : t * math.pi * 8;

                        return DronePreviewCanvas(
                          rotors: selectedDrone.rotors,
                          rotorAngle: rotorAngle,
                          hoverOffset: hover,
                          size: 210.r.clamp(168.0, 230.0),
                          isDark: isDark,
                        );
                      },
                    ),
                  ),
                ),
              ),

              SizedBox(height: 6.h),

              // Nom, description et 3 puces de stats avec fondu croisé (EF-04, EF-05)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Column(
                  key: ValueKey('info-${selectedDrone.id}'),
                  children: [
                    Text(
                      selectedDrone.name,
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      selectedDrone.description,
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 14.h),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        _StatChip(
                          icon: Icons.battery_charging_full_rounded,
                          label:
                              '${selectedDrone.enduranceMin} ${AppStrings.flightUnit}',
                        ),
                        _StatChip(
                          icon: Icons.speed_rounded,
                          label:
                              '${selectedDrone.speedKmh} ${AppStrings.speedUnit}',
                        ),
                        _StatChip(
                          icon: Icons.camera_alt_outlined,
                          label:
                              '${selectedDrone.cameraMp} ${AppStrings.cameraUnit}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 22.h),

              // Liste des 3 cartes de drones sélectionnables (EF-03)
              for (final drone in catalog) ...[
                DroneCard(
                  drone: drone,
                  selected: drone.id == selectedDrone.id,
                  onTap: () => ref
                      .read(selectedDroneIdProvider.notifier)
                      .select(drone.id),
                ),
                SizedBox(height: 10.h),
              ],

              SizedBox(height: 10.h),

              // Bouton principal plein largeur vers Pre-flight check (EF-07)
              PrimaryButton(
                label: AppStrings.continueLabel,
                onPressed: () => context.go(AppRoutes.preflight),
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.r, color: theme.colorScheme.primary),
          SizedBox(width: 5.w),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
