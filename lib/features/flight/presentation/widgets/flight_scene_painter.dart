import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/farm_model.dart';
import '../../domain/flight_state.dart';

/// Peintre 2,5D léger couvrant les 3 vues du vol : Suivi, Caméra et Carte (§5.4, EF-21, EF-60, EF-72, EF-80).
class FlightScenePainter extends CustomPainter {
  const FlightScenePainter({
    required this.farm,
    required this.state,
    required this.rotors,
    required this.isDark,
  });

  final FarmModel farm;
  final FlightState state;
  final int rotors;
  final bool isDark;

  Color _colorForAnomaly(AnomalyType type) {
    return switch (type) {
      AnomalyType.pest => AppColors.alertRed,
      AnomalyType.unhealthy => AppColors.alertOrange,
      AnomalyType.other => AppColors.alertPurple,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    switch (state.viewMode) {
      case FlightViewMode.follow:
        _paintFollowScene(canvas, size);
      case FlightViewMode.camera:
        _paintCameraScene(canvas, size);
      case FlightViewMode.map:
        _paintMapScene(canvas, size);
    }
  }

  void _paintFollowScene(Canvas canvas, Size size) {
    // 1. Ciel dégradé avec soleil (§5.4)
    final skyBottom = size.height * 0.24;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [AppColors.darkBackground, AppColors.darkSkyEnd]
              : const [AppColors.skyBlue, AppColors.mintLight],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // Soleil discret
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.12),
      26,
      Paint()..color = AppColors.droneLightHighlight.withValues(alpha: 0.72),
    );
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.12),
      44,
      Paint()..color = AppColors.droneLightHighlight.withValues(alpha: 0.22),
    );

    // 2. Plateau agricole 2,5D zoomable & déplaçable (EF-25)
    canvas.save();
    final center = Offset(size.width / 2, size.height * 0.56);
    canvas.translate(center.dx + state.panOffsetX, center.dy + state.panOffsetY);
    canvas.scale(state.zoom);
    canvas.translate(-center.dx, -center.dy);

    final worldTop = skyBottom;
    final worldH = size.height - skyBottom + 120;
    final worldRect = Rect.fromLTWH(-40, worldTop, size.width + 80, worldH);

    // Bandes de prairie nuancées
    canvas.drawRect(worldRect, Paint()..color = AppColors.fieldGrassLight);
    const bandCount = 8;
    final bandH = worldH / bandCount;
    for (var i = 0; i < bandCount; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(-40, worldTop + i * bandH, size.width + 80, bandH),
        Paint()..color = AppColors.fieldGrassDark.withValues(alpha: 0.55),
      );
    }

    Offset toWorld(double nx, double ny) =>
        Offset(nx * size.width, worldTop + ny * (size.height - worldTop) * 0.88);

    // Chemins de terre beiges
    final pathPaint = Paint()
      ..color = AppColors.dirtPath
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in farm.paths) {
      if (line.length < 2) continue;
      final p = Path()..moveTo(toWorld(line.first.x, line.first.y).dx, toWorld(line.first.x, line.first.y).dy);
      for (var i = 1; i < line.length; i++) {
        final pt = toWorld(line[i].x, line[i].y);
        p.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(p, pathPaint);
    }

    // Parcelle North Wheat (bandes dorées + teinte des zones stressées — EF-75)
    for (final field in farm.fields) {
      final tl = toWorld(field.x, field.y);
      final br = toWorld(field.x + field.width, field.y + field.height);
      final fieldRect = RRect.fromRectAndRadius(
        Rect.fromPoints(tl, br),
        const Radius.circular(14),
      );
      canvas.drawRRect(fieldRect, Paint()..color = AppColors.wheatGold);

      canvas.save();
      canvas.clipRRect(fieldRect);
      const rows = 10;
      final rowH = (br.dy - tl.dy) / rows;
      for (var i = 0; i < rows; i += 2) {
        canvas.drawRect(
          Rect.fromLTWH(tl.dx, tl.dy + i * rowH, br.dx - tl.dx, rowH * 0.45),
          Paint()..color = AppColors.wheatRow.withValues(alpha: 0.45),
        );
      }

      // Teinte des anomalies présentes dans le champ (EF-75)
      for (final anom in farm.anomalies) {
        final ac = toWorld(anom.x, anom.y);
        final r = anom.radius * size.width;
        final isDetected = state.detectedAnomalies.any((d) => d.id == anom.id);
        canvas.drawCircle(
          ac,
          r,
          Paint()
            ..color = _colorForAnomaly(anom.type)
                .withValues(alpha: isDetected ? 0.45 : 0.22),
        );
      }

      // Traînée cyan translucide des zones déjà scannées (EF-72)
      if (state.scanTrail.length > 1) {
        final trailPaint = Paint()
          ..color = AppColors.cyanScan.withValues(alpha: 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final tp = Path();
        final first = toWorld(state.scanTrail.first.x, state.scanTrail.first.y);
        tp.moveTo(first.dx, first.dy);
        for (var i = 1; i < state.scanTrail.length; i++) {
          final pt = toWorld(state.scanTrail[i].x, state.scanTrail[i].y);
          tp.lineTo(pt.dx, pt.dy);
        }
        canvas.drawPath(tp, trailPaint);
      }
      canvas.restore();

      // Bordure propre de la parcelle
      canvas.drawRRect(
        fieldRect,
        Paint()
          ..color = AppColors.forestGreen.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Cercles blancs sur anomalies détectées (EF-73)
      for (final anom in state.detectedAnomalies) {
        final ac = toWorld(anom.x, anom.y);
        final r = anom.radius * size.width;
        canvas.drawCircle(
          ac,
          r + 4,
          Paint()
            ..color = AppColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        canvas.drawCircle(ac, 5, Paint()..color = _colorForAnomaly(anom.type));
      }
    }

    // Étang bleu
    final pondC = toWorld(farm.pondCenter.x, farm.pondCenter.y);
    canvas.drawOval(
      Rect.fromCenter(
        center: pondC,
        width: farm.pondRx * size.width * 2,
        height: farm.pondRy * (size.height - worldTop) * 1.8,
      ),
      Paint()..color = AppColors.pondBlue,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: pondC.translate(-8, -5),
        width: farm.pondRx * size.width * 0.7,
        height: farm.pondRy * (size.height - worldTop) * 0.5,
      ),
      Paint()..color = AppColors.white.withValues(alpha: 0.25),
    );

    // Héliport « H » avec plots jaunes (§5.4, EF-40)
    final heli = toWorld(farm.helipad.x, farm.helipad.y);
    final heliR = farm.helipadRadius * size.width * 1.15;
    canvas.drawCircle(heli, heliR, Paint()..color = AppColors.textPrimaryLight);
    canvas.drawCircle(
      heli,
      heliR * 0.80,
      Paint()
        ..color = AppColors.droneYellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
    final hPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.8)
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(heli + const Offset(-7, -7), heli + const Offset(-7, 7), hPaint);
    canvas.drawLine(heli + const Offset(7, -7), heli + const Offset(7, 7), hPaint);
    canvas.drawLine(heli + const Offset(-7, 0), heli + const Offset(7, 0), hPaint);

    // Arbres low-poly
    for (final tree in farm.trees) {
      final tc = toWorld(tree.x, tree.y);
      final tr = 15.0 * tree.scale;
      canvas.drawCircle(
        tc + const Offset(3, 4),
        tr,
        Paint()..color = AppColors.treeShadow.withValues(alpha: 0.35),
      );
      canvas.drawCircle(tc, tr, Paint()..color = AppColors.treeFoliage);
      canvas.drawCircle(
        tc + Offset(-tr * 0.25, -tr * 0.25),
        tr * 0.52,
        Paint()..color = AppColors.fieldGrassLight.withValues(alpha: 0.45),
      );
    }

    // Drone + ombre au sol + faisceau cyan de scan (EF-72)
    final groundPos = toWorld(state.droneX, state.droneY);
    final altitudePx = (state.heightM * 3.1).clamp(0.0, 62.0);
    final dronePos = groundPos.translate(0, -altitudePx);

    // Ombre projetée au sol
    final shadowScale = (1.0 - altitudePx / 120.0).clamp(0.5, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: groundPos,
        width: 34 * shadowScale,
        height: 12 * shadowScale,
      ),
      Paint()..color = AppColors.textPrimaryLight.withValues(alpha: 0.28),
    );

    // Faisceau cyan vers le sol pendant le scan
    if (state.phase == FlightPhase.scanning) {
      final beamPath = Path()
        ..moveTo(dronePos.dx, dronePos.dy + 6)
        ..lineTo(groundPos.dx - 28, groundPos.dy + 4)
        ..lineTo(groundPos.dx + 28, groundPos.dy + 4)
        ..close();
      canvas.drawPath(
        beamPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.cyanScan.withValues(alpha: 0.65),
              AppColors.cyanScan.withValues(alpha: 0.10),
            ],
          ).createShader(Rect.fromPoints(dronePos, groundPos)),
      );
    }

    _drawMiniDrone(canvas, dronePos, state.droneTilt, state.rotorAngle, rotors);

    canvas.restore();
  }

  void _paintCameraScene(Canvas canvas, Size size) {
    // Vue embarquée orientée vers le sol avec rendu thermique + multispectral (EF-60)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.cameraBackdrop,
    );

    final offsetX = (0.5 - state.droneX) * size.width * 1.4;
    final offsetY = (0.35 - state.droneY) * size.height * 1.4;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(1.15 * state.zoom);
    canvas.translate(-size.width / 2 + offsetX, -size.height / 2 + offsetY);

    // Bandes de culture en dégradé thermique
    const cols = 10;
    final colW = size.width / cols;
    for (var i = -4; i < cols + 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * colW, -200, colW * 0.72, size.height + 400),
        Paint()
          ..color = (i.isEven ? AppColors.forestGreen : AppColors.wheatGold)
              .withValues(alpha: 0.42),
      );
    }

    // Points d'anomalies thermiques vus du dessus
    for (final anom in farm.anomalies) {
      final p = Offset(anom.x * size.width, anom.y * size.height);
      final isDetected = state.detectedAnomalies.any((d) => d.id == anom.id);
      canvas.drawCircle(
        p,
        anom.radius * size.width * 1.4,
        Paint()
          ..color = _colorForAnomaly(anom.type)
              .withValues(alpha: isDetected ? 0.65 : 0.35),
      );
      if (isDetected) {
        canvas.drawCircle(
          p,
          anom.radius * size.width * 1.5,
          Paint()
            ..color = AppColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
      }
    }
    canvas.restore();

    // Léger voile multispectral cyan
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.cyanScan.withValues(alpha: 0.08),
    );
  }

  void _paintMapScene(Canvas canvas, Size size) {
    // Carte schématique de la ferme (EF-80)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = isDark ? AppColors.darkBackground : AppColors.cream,
    );

    final mapPad = 24.0;
    final mapRect = Rect.fromLTWH(
      mapPad,
      mapPad + 88,
      size.width - mapPad * 2,
      size.height - mapPad * 2 - 260,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(mapRect, const Radius.circular(20)),
      Paint()..color = AppColors.fieldGrassLight.withValues(alpha: 0.42),
    );

    // Quadrillage discret
    final gridPaint = Paint()
      ..color = AppColors.forestGreen.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      final gx = mapRect.left + mapRect.width * i / 6;
      final gy = mapRect.top + mapRect.height * i / 6;
      canvas.drawLine(Offset(gx, mapRect.top), Offset(gx, mapRect.bottom), gridPaint);
      canvas.drawLine(Offset(mapRect.left, gy), Offset(mapRect.right, gy), gridPaint);
    }

    Offset toMap(double nx, double ny) =>
        Offset(mapRect.left + nx * mapRect.width, mapRect.top + ny * mapRect.height);

    // Parcelle North Wheat
    for (final field in farm.fields) {
      final tl = toMap(field.x, field.y);
      final br = toMap(field.x + field.width, field.y + field.height);
      final rect = RRect.fromRectAndRadius(
        Rect.fromPoints(tl, br),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = AppColors.wheatGold.withValues(alpha: 0.78),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.forestGreen
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Étang
    final pondC = toMap(farm.pondCenter.x, farm.pondCenter.y);
    canvas.drawOval(
      Rect.fromCenter(
        center: pondC,
        width: farm.pondRx * mapRect.width * 2,
        height: farm.pondRy * mapRect.height * 2,
      ),
      Paint()..color = AppColors.pondBlue.withValues(alpha: 0.8),
    );

    // Trajet d'exploration
    if (farm.explorationPath.length > 1) {
      final routePath = Path();
      final p0 = toMap(farm.explorationPath.first.x, farm.explorationPath.first.y);
      routePath.moveTo(p0.dx, p0.dy);
      for (var i = 1; i < farm.explorationPath.length; i++) {
        final pt = toMap(farm.explorationPath[i].x, farm.explorationPath[i].y);
        routePath.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        routePath,
        Paint()
          ..color = AppColors.forestGreen.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }

    // Traînée de scan cyan
    if (state.scanTrail.length > 1) {
      final tp = Path();
      final s0 = toMap(state.scanTrail.first.x, state.scanTrail.first.y);
      tp.moveTo(s0.dx, s0.dy);
      for (var i = 1; i < state.scanTrail.length; i++) {
        final pt = toMap(state.scanTrail[i].x, state.scanTrail[i].y);
        tp.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        tp,
        Paint()
          ..color = AppColors.cyanScan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Héliport
    final heli = toMap(farm.helipad.x, farm.helipad.y);
    canvas.drawCircle(heli, 10, Paint()..color = AppColors.textPrimaryLight);
    canvas.drawCircle(
      heli,
      7,
      Paint()
        ..color = AppColors.droneYellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Pins d'anomalies détectées
    for (final anom in state.detectedAnomalies) {
      final p = toMap(anom.x, anom.y);
      canvas.drawCircle(p, 7, Paint()..color = AppColors.white);
      canvas.drawCircle(p, 5, Paint()..color = _colorForAnomaly(anom.type));
    }

    // Marqueur drone en direct
    final dPos = toMap(state.droneX, state.droneY);
    canvas.drawCircle(
      dPos,
      14,
      Paint()..color = AppColors.droneYellow.withValues(alpha: 0.35),
    );
    canvas.drawCircle(dPos, 8, Paint()..color = AppColors.droneYellow);
    canvas.drawCircle(
      dPos,
      8,
      Paint()
        ..color = AppColors.forestGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawMiniDrone(
    Canvas canvas,
    Offset pos,
    double tilt,
    double rotorAngle,
    int rotorCount,
  ) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(tilt);

    final armCount = rotorCount.clamp(4, 8);
    final armPaint = Paint()
      ..color = AppColors.droneArm
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < armCount; i++) {
      final angle = (i / armCount) * math.pi * 2 + math.pi / armCount;
      final rc = Offset(math.cos(angle) * 24, math.sin(angle) * 14);
      canvas.drawLine(Offset.zero, rc, armPaint);
      canvas.drawOval(
        Rect.fromCenter(center: rc, width: 16, height: 6),
        Paint()..color = AppColors.cyanScan.withValues(alpha: 0.42),
      );
      final bx = math.cos(rotorAngle + i) * 7;
      canvas.drawLine(
        rc - Offset(bx, 0),
        rc + Offset(bx, 0),
        Paint()
          ..color = AppColors.droneArm
          ..strokeWidth = 2,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 22, height: 14),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.droneYellow,
    );
    canvas.drawCircle(const Offset(0, 2), 3, Paint()..color = AppColors.cyanScan);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FlightScenePainter oldDelegate) => true;
}
