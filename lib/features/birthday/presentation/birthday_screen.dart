import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../data/models/announcement.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/announcement_repository.dart';
import '../domain/birthday_rule.dart';
import 'widgets/birthday_painter.dart';

/// Annonce d'anniversaire annuelle du 30 décembre (§3.10, §5.6, EF-90 à EF-101).
class BirthdayScreen extends ConsumerStatefulWidget {
  const BirthdayScreen({super.key});

  /// Durée totale de la séquence orchestrée avant la boucle douce (§5.6).
  static const Duration sequenceDuration = Duration(milliseconds: 6000);

  /// Durée de la transition de sortie en fondu (EF-96).
  static const Duration exitFadeDuration = Duration(milliseconds: 500);

  @override
  ConsumerState<BirthdayScreen> createState() => _BirthdayScreenState();
}

class _BirthdayScreenState extends ConsumerState<BirthdayScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final math.Random _random = math.Random(42);
  final List<ConfettiPiece> _confetti = [];

  Duration _lastTick = Duration.zero;
  double _elapsedSeconds = 0.0;
  bool _initialBurstSpawned = false;
  bool _isPaused = false;
  bool _isExiting = false;
  bool _hasNavigated = false;
  Timer? _exitTimer;

  static const List<Color> _confettiPalette = [
    AppColors.forestGreen,
    AppColors.droneYellow,
    AppColors.cyanScan,
    AppColors.white,
    AppColors.droneLightHighlight,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Un seul Ticker pilote la chronologie (0–6 s), la boucle douce et les confettis (§5.6).
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_isPaused || !mounted) {
      _lastTick = elapsed;
      return;
    }

    final delta = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;

    // Ignore un saut anormal après mise en veille.
    final clampedDelta = delta.clamp(0.0, 0.05);
    final nextElapsed = _elapsedSeconds + clampedDelta;

    final maxParticles = _currentAnnouncement().maxParticles.clamp(0, 150);

    // Explosion principale de confettis à 3,0 s (une seule fois — T-15).
    if (!_initialBurstSpawned && nextElapsed >= 3.0) {
      _initialBurstSpawned = true;
      _spawnConfettiBurst(
        count: 110.clamp(0, maxParticles),
        originX: 0.5,
        originY: 0.30,
        maxParticles: maxParticles,
        spawnTime: nextElapsed,
      );
    }

    // Nettoyage des confettis expirés pour préserver 60 fps.
    _confetti.removeWhere((c) => nextElapsed - c.spawnTime > c.lifeSeconds);

    setState(() {
      _elapsedSeconds = nextElapsed;
    });
  }

  Announcement _currentAnnouncement() {
    return ref.read(announcementProvider).value ?? Announcement.fallback;
  }

  void _spawnConfettiBurst({
    required int count,
    required double originX,
    required double originY,
    required int maxParticles,
    required double spawnTime,
  }) {
    if (maxParticles <= 0) return;

    // Respect strict du plafond EF-98 (150 particules simultanées maximum).
    final available = maxParticles - _confetti.length;
    final toSpawn = available >= count ? count : math.max(0, available);
    for (var i = 0; i < toSpawn; i++) {
      final angle = -math.pi + _random.nextDouble() * math.pi;
      final speed = 90.0 + _random.nextDouble() * 210.0;
      _confetti.add(
        ConfettiPiece(
          originX: originX + (_random.nextDouble() - 0.5) * 0.16,
          originY: originY + (_random.nextDouble() - 0.5) * 0.06,
          vx: math.cos(angle) * speed * 0.85,
          vy: math.sin(angle) * speed - 60.0,
          size: 7.0 + _random.nextDouble() * 7.0,
          color: _confettiPalette[_random.nextInt(_confettiPalette.length)],
          rotationSpeed: (_random.nextDouble() - 0.5) * 10.0,
          phase: _random.nextDouble() * math.pi * 2,
          spawnTime: spawnTime,
          lifeSeconds: 2.6 + _random.nextDouble() * 1.4,
        ),
      );
    }
  }

  void _handleSceneTap(TapDownDetails details, BoxConstraints constraints) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion || _elapsedSeconds < 0.5) return;

    final maxParticles = _currentAnnouncement().maxParticles.clamp(0, 150);
    final ox = (details.localPosition.dx / constraints.maxWidth).clamp(0.1, 0.9);
    final oy = (details.localPosition.dy / constraints.maxHeight).clamp(0.1, 0.7);
    _spawnConfettiBurst(
      count: 28,
      originX: ox,
      originY: oy,
      maxParticles: maxParticles,
      spawnTime: _elapsedSeconds,
    );
  }

  void _startExit() {
    if (_isExiting || _hasNavigated) return;
    setState(() => _isExiting = true);
    _exitTimer = Timer(BirthdayScreen.exitFadeDuration, () {
      if (!mounted || _hasNavigated) return;
      _hasNavigated = true;
      final isAuthenticated = ref.read(authControllerProvider).isAuthenticated;
      context.go(isAuthenticated ? AppRoutes.home : AppRoutes.auth);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause et reprise exactes au même point sans doublon de confettis (EF-98, T-15).
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _isPaused = true;
    } else if (state == AppLifecycleState.resumed) {
      _isPaused = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final announcement =
        ref.watch(announcementProvider).value ?? Announcement.fallback;
    final now = ref.watch(currentDateProvider)();
    final dateLabel = announcement.formatFrenchDate(now);

    final timelineT = reduceMotion
        ? 1.0
        : (_elapsedSeconds / 6.0).clamp(0.0, 1.0);
    final tSec = timelineT * 6.0;

    final skipEnabled = reduceMotion || _elapsedSeconds >= 1.0;
    final continueVisible = reduceMotion || tSec >= 5.0;
    final continueOpacity = reduceMotion
        ? 1.0
        : Curves.easeOut.transform(((tSec - 5.0) / 0.8).clamp(0.0, 1.0));

    final dateOpacity = reduceMotion
        ? 1.0
        : Curves.easeOut.transform(((tSec - 4.2) / 0.7).clamp(0.0, 1.0));

    return Scaffold(
      body: AnimatedOpacity(
        opacity: _isExiting ? 0.0 : 1.0,
        duration: BirthdayScreen.exitFadeDuration,
        curve: Curves.easeOut,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _handleSceneTap(d, constraints),
              child: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.mintLight, AppColors.skyBlue],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Couche d'animations CustomPainter (halo, drone, ballons, confettis)
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: BirthdayPainter(
                          timelineT: timelineT,
                          ambientSeconds: _elapsedSeconds,
                          confetti: _confetti,
                          bannerText: AppStrings.appName,
                          reduceMotion: reduceMotion,
                        ),
                      ),
                    ),

                    // Contenu principal lisible (contraste élevé ≥ 4,5:1 — EF-97)
                    SafeArea(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.w,
                          vertical: 16.h,
                        ),
                        child: Column(
                          children: [
                            // Bouton « Passer » discret en haut à droite (zone tactile ≥ 48 dp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Opacity(
                                opacity: skipEnabled ? 1.0 : 0.45,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(64, 48),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16.w,
                                    ),
                                    backgroundColor: AppColors.white
                                        .withValues(alpha: 0.78),
                                    foregroundColor: AppColors.birthdayTextInk,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24.r),
                                    ),
                                  ),
                                  onPressed: skipEnabled ? _startExit : null,
                                  child: const Text(AppStrings.skip),
                                ),
                              ),
                            ),

                            const Spacer(flex: 3),

                            // Titre « Joyeux anniversaire ! » lettre par lettre (2,0 – 3,0 s)
                            _AnimatedLettersTitle(
                              title: announcement.title,
                              tSec: tSec,
                              reduceMotion: reduceMotion,
                            ),

                            SizedBox(height: 16.h),

                            // Nom mis en valeur mot par mot avec brillance dorée (3,0 – 4,2 s)
                            _ShimmerRecipientName(
                              name: announcement.name,
                              tSec: tSec,
                              ambientSeconds: _elapsedSeconds,
                              reduceMotion: reduceMotion,
                            ),

                            SizedBox(height: 14.h),

                            // Date courante et message court (4,2 – 5,0 s)
                            Opacity(
                              opacity: dateOpacity,
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  reduceMotion ? 0 : (1.0 - dateOpacity) * 14,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14.w,
                                        vertical: 6.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.white
                                            .withValues(alpha: 0.85),
                                        borderRadius:
                                            BorderRadius.circular(20.r),
                                      ),
                                      child: Text(
                                        dateLabel,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: AppColors.forestGreen,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 14.h),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 18.w,
                                        vertical: 14.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.white
                                            .withValues(alpha: 0.84),
                                        borderRadius:
                                            BorderRadius.circular(18.r),
                                      ),
                                      child: Text(
                                        announcement.message,
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          color: AppColors.birthdayTextInk,
                                          height: 1.4,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const Spacer(flex: 2),

                            // Bouton « Continuer → » visible et actif dès 5,0 s (EF-95)
                            IgnorePointer(
                              ignoring: !continueVisible,
                              child: Opacity(
                                opacity: continueOpacity,
                                child: PrimaryButton(
                                  label: AppStrings.continueLabel,
                                  onPressed: continueVisible ? _startExit : null,
                                ),
                              ),
                            ),
                            SizedBox(height: 10.h),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AnimatedLettersTitle extends StatelessWidget {
  const _AnimatedLettersTitle({
    required this.title,
    required this.tSec,
    required this.reduceMotion,
  });

  final String title;
  final double tSec;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineLarge?.copyWith(
          color: AppColors.forestGreen,
          fontSize: 30.sp.clamp(24.0, 36.0),
          fontWeight: FontWeight.w800,
        );

    if (reduceMotion) {
      return Text(
        title,
        style: style,
        textAlign: TextAlign.center,
      );
    }

    final chars = title.split('');
    return Semantics(
      container: true,
      label: title,
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          children: List.generate(chars.length, (index) {
            final start = 2.0 + index * 0.04;
            final progress = ((tSec - start) / 0.35).clamp(0.0, 1.0);
            final ease = Curves.easeOutBack.transform(progress);
            final opacity = progress.clamp(0.0, 1.0);

            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, (1.0 - ease) * 18.0),
                child: Text(chars[index], style: style),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ShimmerRecipientName extends StatelessWidget {
  const _ShimmerRecipientName({
    required this.name,
    required this.tSec,
    required this.ambientSeconds,
    required this.reduceMotion,
  });

  final String name;
  final double tSec;
  final double ambientSeconds;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final words = name.split(' ');
    final baseStyle = Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontSize: 27.sp.clamp(22.0, 32.0),
          fontWeight: FontWeight.w900,
          color: AppColors.birthdayTextInk,
          letterSpacing: 0.2,
          height: 1.25,
        );

    if (reduceMotion) {
      return Text(
        name,
        style: baseStyle,
        textAlign: TextAlign.center,
      );
    }

    final shimmerShift = ((ambientSeconds - 3.6) % 2.8) / 2.8;
    final shimmerActive = tSec >= 3.6;

    Widget content = Semantics(
      container: true,
      label: name,
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8.w,
          runSpacing: 4.h,
          children: List.generate(words.length, (index) {
            final start = 3.0 + index * 0.25;
            final progress = ((tSec - start) / 0.45).clamp(0.0, 1.0);
            final ease = Curves.easeOutCubic.transform(progress);

            return Opacity(
              opacity: ease,
              child: Transform.translate(
                offset: Offset(0, (1.0 - ease) * 14.0),
                child: Text(words[index], style: baseStyle),
              ),
            );
          }),
        ),
      ),
    );

    if (shimmerActive) {
      content = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final stop = (shimmerShift * 1.6 - 0.3).clamp(-0.3, 1.3);
          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              AppColors.birthdayTextInk,
              AppColors.birthdayGoldDark,
              AppColors.droneYellow,
              AppColors.birthdayGoldDark,
              AppColors.birthdayTextInk,
            ],
            stops: [
              (stop - 0.25).clamp(0.0, 1.0),
              (stop - 0.08).clamp(0.0, 1.0),
              stop.clamp(0.0, 1.0),
              (stop + 0.08).clamp(0.0, 1.0),
              (stop + 0.25).clamp(0.0, 1.0),
            ],
          ).createShader(bounds);
        },
        child: content,
      );
    }

    return content;
  }
}
