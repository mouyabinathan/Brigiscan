import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Particule de confetti (limitée à 150 simultanées — EF-98).
class ConfettiPiece {
  ConfettiPiece({
    required this.originX,
    required this.originY,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.rotationSpeed,
    required this.phase,
    required this.spawnTime,
    required this.lifeSeconds,
  });

  final double originX;
  final double originY;
  final double vx;
  final double vy;
  final double size;
  final Color color;
  final double rotationSpeed;
  final double phase;
  final double spawnTime;
  final double lifeSeconds;
}

/// Peintre léger regroupant le halo, le drone avec banderole, les ballons
/// low-poly, les bouquets de particules lumineuses et les confettis (§5.6).
class BirthdayPainter extends CustomPainter {
  const BirthdayPainter({
    required this.timelineT,
    required this.ambientSeconds,
    required this.confetti,
    required this.bannerText,
    required this.reduceMotion,
  });

  /// Progression de la chronologie principale (0.0 → 1.0 sur 6,0 s).
  final double timelineT;

  /// Temps cumulé (secondes) pour l'ambiance en boucle et les confettis au toucher.
  final double ambientSeconds;

  /// Liste active des confettis (plafonnée à `maxParticles`, ≤ 150).
  final List<ConfettiPiece> confetti;

  /// Texte court affiché sur la banderole tirée par le drone.
  final String bannerText;

  /// Si vrai, aucun élément en mouvement ni particule n'est dessiné (EF-97).
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final tSec = timelineT * 6.0;

    // 1. Halo radial qui s'ouvre (0,0 – 0,5 s) puis pulse doucement après 6,0 s
    final haloOpen = Curves.easeOut.transform((tSec / 0.5).clamp(0.0, 1.0));
    final pulse = reduceMotion
        ? 0.0
        : (tSec >= 6.0 ? math.sin(ambientSeconds * 1.8) * 0.045 : 0.0);
    final haloRadius = size.shortestSide * (0.48 * haloOpen + pulse);
    if (haloRadius > 0) {
      final haloPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.white.withValues(alpha: 0.62),
            AppColors.droneLightHighlight.withValues(alpha: 0.22),
            AppColors.skyBlue.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: haloRadius));
      canvas.drawCircle(center, haloRadius, haloPaint);
    }

    if (reduceMotion) return;

    // 2. Bouquets de particules lumineuses en arrière-plan (3,5 – 5,0 s)
    if (tSec >= 3.5) {
      _drawFireworkBursts(canvas, size, tSec);
    }

    // 3. Ballons low-poly qui montent depuis le bas (3,5 – 5,0 s+)
    if (tSec >= 3.5) {
      _drawBalloons(canvas, size, tSec);
    }

    // 4. Drone Brigi+ Scan jaune tirant une banderole ondulante (0,5 – 3,0 s)
    if (tSec >= 0.5 && tSec <= 3.15) {
      _drawDroneAndBanner(canvas, size, tSec);
    }

    // 5. Pluie / explosion de confettis (3,0 s+ et touches utilisateur)
    _drawConfetti(canvas, size, tSec);
  }

  void _drawDroneAndBanner(Canvas canvas, Size size, double tSec) {
    final enterP = Curves.easeOutCubic.transform(((tSec - 0.5) / 1.5).clamp(0.0, 1.0));
    final exitP = tSec > 2.1
        ? Curves.easeInCubic.transform(((tSec - 2.1) / 0.9).clamp(0.0, 1.0))
        : 0.0;

    final startX = -size.width * 0.22;
    final targetX = size.width * 0.54;
    final x = startX + (targetX - startX) * enterP + exitP * size.width * 0.22;

    final baseY = size.height * 0.22;
    final arcY = math.sin(enterP * math.pi) * -18.0;
    final exitY = -exitP * size.height * 0.38;
    final y = baseY + arcY + exitY;

    final droneCenter = Offset(x, y);
    final tilt = (1.0 - enterP) * 0.14 - exitP * 0.22;

    // Banderole ondulante tirée à gauche du drone
    final bannerWidth = (size.width * 0.46).clamp(130.0, 200.0) *
        (0.25 + 0.75 * enterP);
    final bannerHeight = 32.0;
    final bannerRight = droneCenter.dx - 28.0;
    final bannerLeft = bannerRight - bannerWidth;

    final cordPaint = Paint()
      ..color = AppColors.forestGreen.withValues(alpha: 0.8)
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(droneCenter.dx - 16, droneCenter.dy),
      Offset(bannerRight, droneCenter.dy + 2),
      cordPaint,
    );

    final wave1 = math.sin(tSec * 8.0) * 5.0;
    final wave2 = math.cos(tSec * 8.0) * 4.0;
    final bannerPath = Path()
      ..moveTo(bannerRight, droneCenter.dy - bannerHeight / 2)
      ..quadraticBezierTo(
        bannerRight - bannerWidth * 0.5,
        droneCenter.dy - bannerHeight / 2 + wave1,
        bannerLeft,
        droneCenter.dy - bannerHeight / 2 + wave2,
      )
      ..lineTo(bannerLeft + 8, droneCenter.dy + wave2)
      ..lineTo(bannerLeft, droneCenter.dy + bannerHeight / 2 + wave2)
      ..quadraticBezierTo(
        bannerRight - bannerWidth * 0.5,
        droneCenter.dy + bannerHeight / 2 + wave1,
        bannerRight,
        droneCenter.dy + bannerHeight / 2,
      )
      ..close();

    final bannerPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.forestGreen, AppColors.droneYellow],
      ).createShader(
        Rect.fromLTWH(bannerLeft, droneCenter.dy - bannerHeight, bannerWidth, bannerHeight * 2),
      );
    canvas.drawPath(bannerPath, bannerPaint);

    if (enterP > 0.45 && bannerWidth > 100) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: bannerText,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: bannerWidth - 18);
      textPainter.paint(
        canvas,
        Offset(
          bannerLeft + (bannerWidth - textPainter.width) / 2 + 2,
          droneCenter.dy - textPainter.height / 2 + wave1 * 0.35,
        ),
      );
    }

    // Mini drone jaune Brigi+ Scan
    canvas.save();
    canvas.translate(droneCenter.dx, droneCenter.dy);
    canvas.rotate(tilt);

    final armPaint = Paint()
      ..color = AppColors.droneArm
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-22, -6), const Offset(22, -6), armPaint);

    // Hélices rotatives floutées
    final rotorPaint = Paint()
      ..color = AppColors.cyanScan.withValues(alpha: 0.42);
    final bladePaint = Paint()
      ..color = AppColors.droneArm.withValues(alpha: 0.85)
      ..strokeWidth = 2.0;
    final spin = tSec * 28.0;
    for (final rx in const [-22.0, 22.0]) {
      final rc = Offset(rx, -10);
      canvas.drawOval(Rect.fromCenter(center: rc, width: 22, height: 6), rotorPaint);
      final dx = math.cos(spin) * 10;
      canvas.drawLine(rc - Offset(dx, 0), rc + Offset(dx, 0), bladePaint);
    }

    // Corps jaune low-poly
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 30, height: 15),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.droneYellow,
    );
    // Petite lumière cyan
    canvas.drawCircle(const Offset(10, 0), 3.0, Paint()..color = AppColors.cyanScan);
    canvas.restore();
  }

  void _drawBalloons(Canvas canvas, Size size, double tSec) {
    final balloonColors = [
      AppColors.droneYellow,
      AppColors.forestGreen,
      AppColors.cyanScan,
      AppColors.alertOrange,
      AppColors.alertPurple,
      AppColors.droneLightHighlight,
      AppColors.forestGreen,
    ];
    final xFractions = [0.10, 0.22, 0.34, 0.68, 0.80, 0.90, 0.50];

    final elapsed = tSec - 3.5;
    final loopDrift = tSec >= 6.0 ? math.sin(ambientSeconds * 1.1) * 8.0 : 0.0;

    for (var i = 0; i < balloonColors.length; i++) {
      final delay = i * 0.14;
      final localT = ((elapsed - delay) / 1.9).clamp(0.0, 1.0);
      if (localT <= 0) continue;

      final rise = Curves.easeOutCubic.transform(localT);
      final targetY = size.height * (i.isEven ? 0.18 : 0.28) + loopDrift * (i.isEven ? 1 : -1);
      final startY = size.height + 50;
      final y = startY + (targetY - startY) * rise;
      final sway = math.sin(ambientSeconds * 1.6 + i * 1.3) * 8.0;
      final x = size.width * xFractions[i] + sway;

      // Ficelle
      final stringPaint = Paint()
        ..color = AppColors.textPrimaryLight.withValues(alpha: 0.28)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, y + 22), Offset(x - sway * 0.4, y + 58), stringPaint);

      // Ballon low-poly (losange arrondi stylisé)
      final rect = Rect.fromCenter(center: Offset(x, y), width: 30, height: 38);
      canvas.drawOval(
        rect,
        Paint()..color = balloonColors[i].withValues(alpha: 0.88),
      );
      // Reflet clair
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x - 6, y - 8), width: 7, height: 11),
        Paint()..color = AppColors.white.withValues(alpha: 0.45),
      );
    }
  }

  void _drawFireworkBursts(Canvas canvas, Size size, double tSec) {
    final origins = [
      Offset(size.width * 0.22, size.height * 0.24),
      Offset(size.width * 0.78, size.height * 0.22),
      Offset(size.width * 0.50, size.height * 0.14),
    ];
    final colors = [
      AppColors.droneYellow,
      AppColors.cyanScan,
      AppColors.forestGreen,
    ];

    for (var b = 0; b < origins.length; b++) {
      final start = 3.5 + b * 0.35;
      final progress = ((tSec - start) / 1.1).clamp(0.0, 1.0);
      if (progress <= 0 || progress >= 1.0) continue;

      final ease = Curves.easeOut.transform(progress);
      final alpha = (1.0 - progress).clamp(0.0, 1.0);
      final paint = Paint()..color = colors[b].withValues(alpha: alpha * 0.85);

      const sparkCount = 12;
      for (var i = 0; i < sparkCount; i++) {
        final angle = (i / sparkCount) * math.pi * 2;
        final radius = 14.0 + ease * 58.0;
        final p = origins[b] + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
        canvas.drawCircle(p, 3.2 * (1.0 - ease * 0.45), paint);
      }
    }
  }

  void _drawConfetti(Canvas canvas, Size size, double tSec) {
    const gravity = 280.0;

    for (final c in confetti) {
      final age = ambientSeconds - c.spawnTime;
      if (age < 0 || age > c.lifeSeconds) continue;

      final lifeProgress = (age / c.lifeSeconds).clamp(0.0, 1.0);
      final x = c.originX * size.width + c.vx * age;
      final y = c.originY * size.height + c.vy * age + 0.5 * gravity * age * age;
      if (y > size.height + 24) continue;

      final alpha = lifeProgress > 0.7
          ? ((1.0 - lifeProgress) / 0.3).clamp(0.0, 1.0)
          : 1.0;

      final angle = c.phase + c.rotationSpeed * age;
      final flipY = math.cos(angle * 1.4).abs().clamp(0.25, 1.0);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: c.size,
          height: c.size * 0.55 * flipY,
        ),
        Paint()..color = c.color.withValues(alpha: alpha),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant BirthdayPainter oldDelegate) {
    return oldDelegate.timelineT != timelineT ||
        oldDelegate.ambientSeconds != ambientSeconds ||
        oldDelegate.confetti.length != confetti.length ||
        oldDelegate.reduceMotion != reduceMotion;
  }
}
