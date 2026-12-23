import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Lightweight low-poly drone emblem drawn with CustomPainter (§5.4).
/// Avoids heavy image assets and scales crisply on every screen density.
class BrigiDroneLogo extends StatelessWidget {
  const BrigiDroneLogo({
    super.key,
    required this.size,
    required this.rotorAngle,
    this.isDark = false,
  });

  final double size;
  final double rotorAngle;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrigiDronePainter(
          rotorAngle: rotorAngle,
          isDark: isDark,
        ),
      ),
    );
  }
}

class _BrigiDronePainter extends CustomPainter {
  const _BrigiDronePainter({
    required this.rotorAngle,
    required this.isDark,
  });

  final double rotorAngle;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final unit = size.width;

    // Soft outer halo behind the badge
    final haloPaint = Paint()
      ..color = (isDark ? AppColors.accentGreenDark : AppColors.white)
          .withValues(alpha: isDark ? 0.14 : 0.45);
    canvas.drawCircle(center, unit * 0.48, haloPaint);

    // Inner circular badge
    final badgePaint = Paint()
      ..color = isDark ? AppColors.darkSurface : AppColors.white;
    canvas.drawCircle(center, unit * 0.39, badgePaint);

    // Subtle green ring around badge
    final ringPaint = Paint()
      ..color = (isDark ? AppColors.accentGreenDark : AppColors.forestGreen)
          .withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.018;
    canvas.drawCircle(center, unit * 0.39, ringPaint);

    // Four diagonal arms
    final armOffset = unit * 0.175;
    final rotorCenters = [
      center + Offset(-armOffset, -armOffset),
      center + Offset(armOffset, -armOffset),
      center + Offset(-armOffset, armOffset),
      center + Offset(armOffset, armOffset),
    ];

    final armPaint = Paint()
      ..color = isDark ? AppColors.textSecondaryDark : AppColors.droneArm
      ..strokeWidth = unit * 0.038
      ..strokeCap = StrokeCap.round;

    for (final rotorCenter in rotorCenters) {
      canvas.drawLine(center, rotorCenter, armPaint);
    }

    // Four rotors with subtle spin blur ring
    final rotorRadius = unit * 0.095;
    final blurRingPaint = Paint()
      ..color = AppColors.cyanScan.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;
    final rotorStrokePaint = Paint()
      ..color = AppColors.cyanScan.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.012;
    final bladePaint = Paint()
      ..color = (isDark ? AppColors.textPrimaryDark : AppColors.droneArm)
          .withValues(alpha: 0.85)
      ..strokeWidth = unit * 0.018
      ..strokeCap = StrokeCap.round;
    final hubPaint = Paint()..color = AppColors.cyanScan;

    for (var i = 0; i < rotorCenters.length; i++) {
      final rc = rotorCenters[i];
      canvas.drawCircle(rc, rotorRadius, blurRingPaint);
      canvas.drawCircle(rc, rotorRadius, rotorStrokePaint);

      final phase = rotorAngle + (i.isEven ? 0.0 : math.pi / 4);
      final dx = math.cos(phase) * rotorRadius * 0.82;
      final dy = math.sin(phase) * rotorRadius * 0.82;
      canvas.drawLine(rc - Offset(dx, dy), rc + Offset(dx, dy), bladePaint);

      canvas.drawCircle(rc, unit * 0.02, hubPaint);
    }

    // Drone central body (rounded diamond/hexagon style, drone yellow §5.1)
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: unit * 0.22,
        height: unit * 0.27,
      ),
      Radius.circular(unit * 0.08),
    );
    final bodyPaint = Paint()..color = AppColors.droneYellow;
    canvas.drawRRect(bodyRect, bodyPaint);

    // Top highlight facet for a low-poly look
    final highlightPath = Path()
      ..moveTo(center.dx, center.dy - unit * 0.115)
      ..lineTo(center.dx + unit * 0.08, center.dy - unit * 0.01)
      ..lineTo(center.dx, center.dy + unit * 0.02)
      ..lineTo(center.dx - unit * 0.08, center.dy - unit * 0.01)
      ..close();
    final highlightPaint = Paint()
      ..color = AppColors.droneLightHighlight.withValues(alpha: 0.75);
    canvas.drawPath(highlightPath, highlightPaint);

    // Central multispectral eye / camera lens
    final lensOuterPaint = Paint()..color = AppColors.forestGreen;
    canvas.drawCircle(center + Offset(0, unit * 0.025), unit * 0.042, lensOuterPaint);
    final lensInnerPaint = Paint()..color = AppColors.cyanScan;
    canvas.drawCircle(center + Offset(0, unit * 0.025), unit * 0.02, lensInnerPaint);
  }

  @override
  bool shouldRepaint(covariant _BrigiDronePainter oldDelegate) {
    return oldDelegate.rotorAngle != rotorAngle || oldDelegate.isDark != isDark;
  }
}
