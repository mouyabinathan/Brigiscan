import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/drone_model.dart';

/// Carte de sélection d'un drone (EF-03).
class DroneCard extends StatelessWidget {
  const DroneCard({
    super.key,
    required this.drone,
    required this.selected,
    required this.onTap,
  });

  final DroneModel drone;
  final bool selected;
  final VoidCallback onTap;

  Color _accentForRotors(int rotors) {
    return switch (rotors) {
      4 => AppColors.cyanScan,
      6 => AppColors.forestGreen,
      _ => AppColors.droneYellow,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = _accentForRotors(drone.rotors);
    final borderColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: '${drone.name}, ${drone.label}',
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: borderColor,
                width: selected ? 2.0 : 1.0,
              ),
              color: selected
                  ? (isDark
                      ? theme.colorScheme.primaryContainer.withValues(alpha: 0.45)
                      : AppColors.mintLight.withValues(alpha: 0.55))
                  : theme.colorScheme.surface,
            ),
            child: Row(
              children: [
                Container(
                  width: 42.r,
                  height: 42.r,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.25 : 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.toys_rounded,
                    size: 22.r,
                    color: accent == AppColors.droneYellow
                        ? AppColors.birthdayGoldDark
                        : accent,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        drone.name,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        '${drone.label} · ${drone.rotors} rotors',
                        style: theme.textTheme.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  width: 22.r,
                  height: 22.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Container(
                          width: 10.r,
                          height: 10.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
