import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

/// Indicateur de progression à points du parcours de vol (EF-01, EF-10).
class StepProgressDots extends StatelessWidget {
  const StepProgressDots({
    super.key,
    required this.currentStep,
    this.totalSteps = 4,
  });

  /// Étape active (indexée à partir de 1).
  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      label: 'Étape $currentStep sur $totalSteps',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(totalSteps, (index) {
            final stepNumber = index + 1;
            final isActive = stepNumber == currentStep;
            final isCompleted = stepNumber < currentStep;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut,
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              width: isActive ? 22.w : 8.w,
              height: 8.h.clamp(7.0, 9.0),
              decoration: BoxDecoration(
                color: isActive || isCompleted
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(8.r),
              ),
            );
          }),
        ),
      ),
    );
  }
}
