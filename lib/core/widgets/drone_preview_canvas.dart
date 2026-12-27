import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Aperçu 2,5D léger d'un drone (4, 6 ou 8 rotors) posé sur une plateforme
/// circulaire ou un héliport « H » (§5.4, EF-02, EF-11).
class DronePreviewCanvas extends StatelessWidget {
  const DronePreviewCanvas({
    super.key,
    required this.rotors,
    required this.rotorAngle,
    this.hoverOffset = 0.0,
    this.helipadMode = false,
    this.size = 200,
    this.isDark = false,
    this.rotorsSpinning = true,
  });

  final int rotors;
  final double rotorAngle;
  final double hoverOffset;
  final bool helipadMode;
  final double size;
  final bool isDark;
  final bool rotorsSpinning;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.86,
      child: CustomPaint(
        painter: _DronePreviewPainter(
          rotors: rotors,
          rotorAngle: rotorAngle,
          hoverOffset: hoverOffset,
          helipadMode: helipadMode,
          isDark: isDark,
          rotorsSpinning: rotorsSpinning,
        ),
      ),
    );
  }
}

class _DronePreviewPainter extends CustomPainter {
  const _DronePreviewPainter({
    required this.rotors,
    required this.rotorAngle,
    required this.hoverOffset,
    required this.helipadMode,
    required this.isDark,
    required this.rotorsSpinning,
  });

  final int rotors;
  final double rotorAngle;
  final double hoverOffset;
  final bool helipadMode;
  final bool isDark;
  final bool rotorsSpinning;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final platformCenter = Offset(cx, size.height * 0.72);
    final platformW = size.width * 0.84;
    final platformH = size.height * 0.30;

    // 1. Plateforme circulaire (ou héliport sombre avec anneau jaune — EF-11)
    final baseRect = Rect.fromCenter(
      center: platformCenter.translate(0, 9),
      width: platformW,
      height: platformH,
    );
    final topRect = Rect.fromCenter(
      center: platformCenter,
      width: platformW,
      height: platformH,
    );

    canvas.drawOval(
      baseRect,
      Paint()
        ..color = (helipadMode
                ? AppColors.droneArm
                : (isDark ? AppColors.darkBackground : AppColors.forestGreen))
            .withValues(alpha: helipadMode ? 0.92 : 0.22),
    );

    canvas.drawOval(
      topRect,
      Paint()
        ..color = helipadMode
            ? AppColors.textPrimaryLight
            : (isDark ? AppColors.darkSurface : AppColors.white),
    );

    if (helipadMode) {
      // Anneau jaune + plots jaunes + marquage H (§5.4)
      canvas.drawOval(
        Rect.fromCenter(
          center: platformCenter,
          width: platformW * 0.82,
          height: platformH * 0.78,
        ),
        Paint()
          ..color = AppColors.droneYellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );

      final hPaint = Paint()
        ..color = AppColors.white.withValues(alpha: 0.72)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        platformCenter + const Offset(-14, -10),
        platformCenter + const Offset(-14, 10),
        hPaint,
      );
      canvas.drawLine(
        platformCenter + const Offset(14, -10),
        platformCenter + const Offset(14, 10),
        hPaint,
      );
      canvas.drawLine(
        platformCenter + const Offset(-14, 0),
        platformCenter + const Offset(14, 0),
        hPaint,
      );

      for (var i = 0; i < 4; i++) {
        final angle = i * math.pi / 2 + math.pi / 4;
        final px = cx + math.cos(angle) * platformW * 0.44;
        final py = platformCenter.dy + math.sin(angle) * platformH * 0.44;
        canvas.drawCircle(Offset(px, py), 3.6, Paint()..color = AppColors.droneYellow);
      }
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: platformCenter,
          width: platformW * 0.84,
          height: platformH * 0.80,
        ),
        Paint()
          ..color = (isDark ? AppColors.accentGreenDark : AppColors.forestGreen)
              .withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // 2. Ombre douce sous le drone
    final shadowScale = (1.0 - hoverOffset.abs() * 0.02).clamp(0.8, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: platformCenter.translate(0, -1),
        width: size.width * 0.40 * shadowScale,
        height: size.height * 0.11 * shadowScale,
      ),
      Paint()..color = AppColors.textPrimaryLight.withValues(alpha: 0.18),
    );

    // 3. Corps du drone en perspective 2,5D (4, 6 ou 8 rotors)
    final droneCenter = Offset(cx, size.height * 0.44 + hoverOffset);
    final armRadiusX = size.width * 0.30;
    final armRadiusY = size.height * 0.16;

    final armPaint = Paint()
      ..color = isDark ? AppColors.textSecondaryDark : AppColors.droneArm
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round;

    final rotorPositions = <Offset>[];
    final safeRotors = rotors.clamp(4, 8);
    for (var i = 0; i < safeRotors; i++) {
      final angle = (i / safeRotors) * math.pi * 2 + math.pi / safeRotors;
      final p = droneCenter +
          Offset(math.cos(angle) * armRadiusX, math.sin(angle) * armRadiusY);
      rotorPositions.add(p);
      canvas.drawLine(droneCenter, p, armPaint);
    }

    // Pieds d'atterrissage discrets
    final legPaint = Paint()
      ..color = isDark ? AppColors.textSecondaryDark : AppColors.droneArm
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      droneCenter + const Offset(-14, 10),
      droneCenter + const Offset(-20, 26),
      legPaint,
    );
    canvas.drawLine(
      droneCenter + const Offset(14, 10),
      droneCenter + const Offset(20, 26),
      legPaint,
    );

    // Rotors & hélices en perspective elliptique
    final rotorW = size.width * (safeRotors == 8 ? 0.17 : 0.21);
    final rotorH = rotorW * 0.36;

    for (var i = 0; i < rotorPositions.length; i++) {
      final rc = rotorPositions[i];
      if (rotorsSpinning) {
        canvas.drawOval(
          Rect.fromCenter(center: rc, width: rotorW, height: rotorH),
          Paint()..color = AppColors.cyanScan.withValues(alpha: 0.26),
        );
        canvas.drawOval(
          Rect.fromCenter(center: rc, width: rotorW, height: rotorH),
          Paint()
            ..color = AppColors.cyanScan.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      final phase = rotorAngle + i * 0.85;
      final bx = math.cos(phase) * (rotorW * 0.45);
      final by = math.sin(phase) * (rotorH * 0.42);
      canvas.drawLine(
        rc - Offset(bx, by),
        rc + Offset(bx, by),
        Paint()
          ..color = (isDark ? AppColors.textPrimaryDark : AppColors.droneArm)
              .withValues(alpha: 0.88)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );

      canvas.drawCircle(rc, 3.0, Paint()..color = AppColors.cyanScan);
    }

    // Fuselage central jaune drone (#F2B01E)
    final bodyW = size.width * (safeRotors == 8 ? 0.28 : 0.24);
    final bodyH = size.height * 0.14;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: droneCenter, width: bodyW, height: bodyH),
      const Radius.circular(14),
    );
    canvas.drawRRect(bodyRect, Paint()..color = AppColors.droneYellow);

    // Reflet supérieur low-poly
    final highlightPath = Path()
      ..moveTo(droneCenter.dx, droneCenter.dy - bodyH * 0.48)
      ..lineTo(droneCenter.dx + bodyW * 0.36, droneCenter.dy)
      ..lineTo(droneCenter.dx, droneCenter.dy + bodyH * 0.18)
      ..lineTo(droneCenter.dx - bodyW * 0.36, droneCenter.dy)
      ..close();
    canvas.drawPath(
      highlightPath,
      Paint()..color = AppColors.droneLightHighlight.withValues(alpha: 0.82),
    );

    // Capteur multispectral sous le nez
    final camCenter = droneCenter + Offset(0, bodyH * 0.34);
    canvas.drawCircle(camCenter, 7.2, Paint()..color = AppColors.forestGreen);
    canvas.drawCircle(camCenter, 3.6, Paint()..color = AppColors.cyanScan);
  }

  @override
  bool shouldRepaint(covariant _DronePreviewPainter oldDelegate) {
    return oldDelegate.rotors != rotors ||
        oldDelegate.rotorAngle != rotorAngle ||
        oldDelegate.hoverOffset != hoverOffset ||
        oldDelegate.helipadMode != helipadMode ||
        oldDelegate.isDark != isDark ||
        oldDelegate.rotorsSpinning != rotorsSpinning;
  }
}
