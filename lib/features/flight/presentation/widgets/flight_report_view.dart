import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/step_progress_dots.dart';
import '../../../../data/models/flight_record.dart';

/// Rapport de fin de vol (EF-83).
class FlightReportView extends StatelessWidget {
  const FlightReportView({
    super.key,
    required this.record,
    required this.onGoHome,
    required this.onGoHistory,
    required this.onNewFlight,
  });

  final FlightRecord record;
  final VoidCallback onGoHome;
  final VoidCallback onGoHistory;
  final VoidCallback onNewFlight;

  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapport de vol'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(18.h),
          child: Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: const StepProgressDots(currentStep: 4, totalSteps: 4),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 78.r,
                  height: 78.r,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.task_alt_rounded,
                    size: 42.r,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                record.status.frenchLabel,
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4.h),
              Text(
                '${record.droneName} · ${record.farmName}',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20.h),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(18.w),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              icon: Icons.timer_outlined,
                              label: 'Durée',
                              value: _formatDuration(record.durationS),
                            ),
                          ),
                          Expanded(
                            child: _MetricTile(
                              icon: Icons.route_rounded,
                              label: 'Distance',
                              value: '${record.distanceM.round()} m',
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 24.h, color: theme.colorScheme.outlineVariant),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              icon: Icons.battery_std_rounded,
                              label: 'Batterie restante',
                              value: '${record.batteryEnd} %',
                            ),
                          ),
                          Expanded(
                            child: _MetricTile(
                              icon: Icons.grass_rounded,
                              label: 'Parcelle scannée',
                              value: record.scannedFields.join(', '),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(18.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alertes détectées (${record.totalAlerts})',
                        style: theme.textTheme.titleMedium,
                      ),
                      SizedBox(height: 12.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _AlertSummaryChip(
                            color: AppColors.alertRed,
                            label: 'Parasites',
                            count: record.pestCount,
                          ),
                          _AlertSummaryChip(
                            color: AppColors.alertOrange,
                            label: 'Affaiblie',
                            count: record.unhealthyCount,
                          ),
                          _AlertSummaryChip(
                            color: AppColors.alertPurple,
                            label: 'Hydrique',
                            count: record.otherCount,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 22.h),
              PrimaryButton(
                label: AppStrings.myFlights,
                onPressed: onGoHistory,
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onNewFlight,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      child: const Text(AppStrings.newFlight),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onGoHome,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      child: const Text(AppStrings.homeTitle),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22.r),
        SizedBox(height: 6.h),
        Text(
          value,
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _AlertSummaryChip extends StatelessWidget {
  const _AlertSummaryChip({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          width: 44.r,
          height: 44.r,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$count',
            style: theme.textTheme.titleLarge?.copyWith(color: color),
          ),
        ),
        SizedBox(height: 6.h),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}
