import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/farm_model.dart';
import '../../drone_selection/presentation/drone_selection_controller.dart';
import '../data/farm_repository.dart';
import '../domain/flight_state.dart';
import 'flight_controller.dart';
import 'widgets/flight_report_view.dart';
import 'widgets/flight_scene_painter.dart';

/// Écran de vol partagé : Takeoff, Farm exploration, Crop scanning, Camera,
/// Map, mode manuel « Piloter », télémétrie et atterrissage (EF-20 à EF-83).
class FlightScreen extends ConsumerStatefulWidget {
  const FlightScreen({super.key});

  @override
  ConsumerState<FlightScreen> createState() => _FlightScreenState();
}

class _FlightScreenState extends ConsumerState<FlightScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _lastScale = 1.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (!mounted) return;
    ref.read(flightControllerProvider.notifier).advance(dt);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(flightControllerProvider.notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      controller.setPaused(true);
    } else if (state == AppLifecycleState.resumed) {
      controller.setPaused(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  Future<void> _confirmAbandon() async {
    final controller = ref.read(flightControllerProvider.notifier);
    controller.setPaused(true);

    final shouldAbandon = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abandonner le vol ?'),
        content: const Text(
          'Le vol en cours sera enregistré avec le statut « Abandonné ».',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Reprendre'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.alertRed,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Abandonner'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (shouldAbandon == true) {
      controller.abandonFlight();
      context.go(AppRoutes.home);
    } else {
      controller.setPaused(false);
    }
  }

  String _formatRec(double seconds) {
    final total = seconds.floor();
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return 'REC $m:$s';
  }

  Color _batteryColor(int percent, ThemeData theme) {
    if (percent <= 15) return AppColors.alertRed;
    if (percent <= 30) return AppColors.alertOrange;
    return theme.colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(flightControllerProvider);
    final controller = ref.read(flightControllerProvider.notifier);
    final farm = ref.watch(farmModelProvider).value ?? FarmModel.fallback;
    final drone = ref.watch(selectedDroneProvider);

    // Écran de rapport affiché une fois le drone posé (EF-82, EF-83)
    if (state.phase == FlightPhase.finished && state.completedRecord != null) {
      return FlightReportView(
        record: state.completedRecord!,
        onGoHome: () => context.go(AppRoutes.home),
        onGoHistory: () => context.go(AppRoutes.history),
        onNewFlight: () => context.go(AppRoutes.droneSelection),
      );
    }

    final phaseIcon = switch (state.phase) {
      FlightPhase.takeoff => Icons.flight_takeoff_rounded,
      FlightPhase.exploration => Icons.explore_rounded,
      FlightPhase.scanning => Icons.radar_rounded,
      FlightPhase.manual => Icons.sports_esports_rounded,
      FlightPhase.landing => Icons.flight_land_rounded,
      FlightPhase.finished => Icons.check_circle_rounded,
    };

    final speedLabel = state.speedMultiplier == state.speedMultiplier.roundToDouble()
        ? '${state.speedMultiplier.round()}x'
        : '${state.speedMultiplier}x';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Scène interactive 2,5D / Caméra / Carte (EF-25 gestes)
          GestureDetector(
            onScaleStart: (_) => _lastScale = 1.0,
            onScaleUpdate: (details) {
              if (details.pointerCount >= 2) {
                controller.adjustZoom(details.scale - _lastScale);
                _lastScale = details.scale;
              } else {
                controller.panScene(
                  details.focalPointDelta.dx,
                  details.focalPointDelta.dy,
                );
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: FlightScenePainter(
                  farm: farm,
                  state: state,
                  rotors: drone.rotors,
                  isDark: isDark,
                ),
              ),
            ),
          ),

          // 2. Superposition viseur caméra embarquée (EF-61)
          if (state.viewMode == FlightViewMode.camera)
            IgnorePointer(
              child: _CameraViewfinderOverlay(
                recText: _formatRec(state.cameraRecSeconds),
                zoomText: '${state.zoom.toStringAsFixed(1)}×',
              ),
            ),

          // 3. Interfaces flottantes (haut, droite, bas)
          SafeArea(
            child: Column(
              children: [
                // Carte d'état en haut (EF-20)
                Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 0),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: AppStrings.closeLabel,
                              visualDensity: VisualDensity.compact,
                              onPressed: _confirmAbandon,
                              icon: const Icon(Icons.close_rounded),
                            ),
                            Container(
                              width: 34.r,
                              height: 34.r,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Icon(
                                phaseIcon,
                                size: 18.r,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.phase.frenchTitle,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontSize: 15.sp,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    state.subtitle,
                                    style: theme.textTheme.labelSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${(state.phaseProgress * 100).round()} %',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6.r),
                          child: LinearProgressIndicator(
                            value: state.phaseProgress.clamp(0.0, 1.0),
                            minHeight: 5.h.clamp(4.0, 6.0),
                            backgroundColor: theme.colorScheme.surfaceContainer,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sélecteur de vue + vitesse (EF-21, EF-22)
                Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(4.r),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                          child: Row(
                            children: FlightViewMode.values.map((mode) {
                              final active = state.viewMode == mode;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => controller.setViewMode(mode),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: EdgeInsets.symmetric(vertical: 8.h),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? theme.colorScheme.primary
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      mode.frenchLabel,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: active
                                            ? theme.colorScheme.onPrimary
                                            : theme.colorScheme.onSurface,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Material(
                        color: theme.colorScheme.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(22.r),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22.r),
                          onTap: controller.cycleSpeed,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 9.h,
                            ),
                            child: Text(
                              '⚡ $speedLabel',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bulle d'information / bandeau d'alerte (EF-24, EF-73)
                if (state.alertBanner != null || state.infoBubble != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 0),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: state.alertBanner != null
                            ? AppColors.alertRed
                            : theme.colorScheme.surface.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.alertBanner != null
                                ? Icons.warning_amber_rounded
                                : Icons.auto_awesome_rounded,
                            size: 16.r,
                            color: state.alertBanner != null
                                ? AppColors.white
                                : theme.colorScheme.primary,
                          ),
                          SizedBox(width: 6.w),
                          Flexible(
                            child: Text(
                              state.alertBanner ?? state.infoBubble!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: state.alertBanner != null
                                    ? AppColors.white
                                    : theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Zone centrale : boutons de zoom à droite (EF-23)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: 12.w),
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(24.r),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Zoomer',
                              onPressed: () => controller.adjustZoom(0.2),
                              icon: const Icon(Icons.add_rounded),
                            ),
                            Divider(
                              height: 1,
                              indent: 8,
                              endIndent: 8,
                              color: theme.colorScheme.outlineVariant,
                            ),
                            IconButton(
                              tooltip: 'Dézoomer',
                              onPressed: () => controller.adjustZoom(-0.2),
                              icon: const Icon(Icons.remove_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Joysticks virtuels si mode manuel actif (EF-81)
                if (state.phase == FlightPhase.manual)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 6.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniJoystick(
                          label: 'Altitude',
                          onChanged: (_, dy) => controller.setManualAltitude(-dy),
                        ),
                        _MiniJoystick(
                          label: 'Direction',
                          onChanged: controller.setManualDirection,
                        ),
                      ],
                    ),
                  ),

                // Tableau de bord de télémétrie et commandes (EF-30 à EF-37)
                Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 12.h),
                  child: Card(
                    color: theme.colorScheme.surface.withValues(alpha: 0.96),
                    child: Padding(
                      padding: EdgeInsets.all(14.w),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 9.r,
                                height: 9.r,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: state.phase == FlightPhase.manual
                                      ? AppColors.alertOrange
                                      : theme.colorScheme.primary,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  state.statusTitle,
                                  style: theme.textTheme.labelLarge,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (state.phase == FlightPhase.scanning ||
                                  state.detectedAnomalies.isNotEmpty) ...[
                                _AlertBadge(
                                  color: AppColors.alertRed,
                                  count: state.pestCount,
                                ),
                                SizedBox(width: 5.w),
                                _AlertBadge(
                                  color: AppColors.alertOrange,
                                  count: state.unhealthyCount,
                                ),
                                SizedBox(width: 5.w),
                                _AlertBadge(
                                  color: AppColors.alertPurple,
                                  count: state.otherCount,
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            children: [
                              Expanded(
                                child: _TelemetryItem(
                                  icon: Icons.battery_std_rounded,
                                  value: '${state.batteryInt} %',
                                  label: 'Batterie',
                                  color: _batteryColor(state.batteryInt, theme),
                                ),
                              ),
                              Expanded(
                                child: _TelemetryItem(
                                  icon: Icons.height_rounded,
                                  value: '${state.heightM.round()} m',
                                  label: 'Hauteur',
                                ),
                              ),
                              Expanded(
                                child: _TelemetryItem(
                                  icon: Icons.speed_rounded,
                                  value: '${state.speedKmh.round()} km/h',
                                  label: 'Vitesse',
                                ),
                              ),
                              Expanded(
                                child: _TelemetryItem(
                                  icon: Icons.gps_fixed_rounded,
                                  value: '${state.satellites} sat',
                                  label: 'GPS',
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: theme.colorScheme.primaryContainer,
                                    foregroundColor:
                                        theme.colorScheme.onPrimaryContainer,
                                    disabledBackgroundColor:
                                        theme.colorScheme.surfaceContainer,
                                    disabledForegroundColor:
                                        theme.colorScheme.onSurfaceVariant,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  onPressed: (state.canFlyManually ||
                                          state.phase == FlightPhase.manual)
                                      ? controller.toggleManualControl
                                      : null,
                                  icon: Icon(
                                    state.phase == FlightPhase.manual
                                        ? Icons.auto_mode_rounded
                                        : Icons.sports_esports_rounded,
                                    size: 18.r,
                                  ),
                                  label: Text(
                                    state.phase == FlightPhase.manual
                                        ? 'Pilote auto'
                                        : 'Piloter',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.roseLight,
                                    foregroundColor: AppColors.alertRed,
                                    disabledBackgroundColor:
                                        theme.colorScheme.surfaceContainer,
                                    disabledForegroundColor:
                                        theme.colorScheme.onSurfaceVariant,
                                    minimumSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  onPressed: state.canLandNow
                                      ? () => controller.landNow()
                                      : null,
                                  icon: Icon(
                                    Icons.flight_land_rounded,
                                    size: 18.r,
                                  ),
                                  label: const Text(
                                    'Atterrir',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryItem extends StatelessWidget {
  const _TelemetryItem({
    required this.icon,
    required this.value,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effective = color ?? theme.colorScheme.onSurface;

    return Column(
      children: [
        Icon(icon, size: 17.r, color: effective),
        SizedBox(height: 2.h),
        Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(
            color: effective,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: theme.textTheme.labelSmall?.copyWith(fontSize: 11.sp)),
      ],
    );
  }
}

class _AlertBadge extends StatelessWidget {
  const _AlertBadge({required this.color, required this.count});

  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: 22.w),
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10.r),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _CameraViewfinderOverlay extends StatelessWidget {
  const _CameraViewfinderOverlay({
    required this.recText,
    required this.zoomText,
  });

  final String recText;
  final String zoomText;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: SizedBox(
            width: 240.r,
            height: 160.r,
            child: CustomPaint(painter: _ReticlePainter()),
          ),
        ),
        Positioned(
          left: 20.w,
          right: 20.w,
          bottom: 215.h,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8.r,
                    height: 8.r,
                    decoration: const BoxDecoration(
                      color: AppColors.alertRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    recText,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                '$zoomText · TILT −32° · THERMIQUE + MULTISPECTRAL',
                style: const TextStyle(
                  color: AppColors.white,
                  fontFamily: 'monospace',
                  fontSize: 10,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.white.withValues(alpha: 0.9)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    const c = 22.0;
    // 4 coins de cadre blancs
    canvas.drawLine(Offset.zero, const Offset(c, 0), p);
    canvas.drawLine(Offset.zero, const Offset(0, c), p);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width - c, 0), p);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, c), p);
    canvas.drawLine(Offset(0, size.height), Offset(c, size.height), p);
    canvas.drawLine(Offset(0, size.height), Offset(0, size.height - c), p);
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width - c, size.height),
      p,
    );
    canvas.drawLine(
      Offset(size.width, size.height),
      Offset(size.width, size.height - c),
      p,
    );

    // Réticule central
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 10, cy), Offset(cx + 10, cy), p);
    canvas.drawLine(Offset(cx, cy - 10), Offset(cx, cy + 10), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniJoystick extends StatefulWidget {
  const _MiniJoystick({required this.label, required this.onChanged});

  final String label;
  final void Function(double dx, double dy) onChanged;

  @override
  State<_MiniJoystick> createState() => _MiniJoystickState();
}

class _MiniJoystickState extends State<_MiniJoystick> {
  Offset _knob = Offset.zero;

  void _update(Offset delta) {
    const maxR = 26.0;
    final clamped = delta.distance > maxR
        ? Offset.fromDirection(delta.direction, maxR)
        : delta;
    setState(() => _knob = clamped);
    widget.onChanged(clamped.dx / maxR, clamped.dy / maxR);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onPanUpdate: (d) => _update(_knob + d.delta),
          onPanEnd: (_) => _update(Offset.zero),
          child: Container(
            width: 78.r,
            height: 78.r,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.forestGreen.withValues(alpha: 0.45),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Transform.translate(
              offset: _knob,
              child: Container(
                width: 30.r,
                height: 30.r,
                decoration: const BoxDecoration(
                  color: AppColors.forestGreen,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          widget.label,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
