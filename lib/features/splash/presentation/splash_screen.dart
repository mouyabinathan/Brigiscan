import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/announcement.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../birthday/data/announcement_repository.dart';
import '../../birthday/domain/birthday_rule.dart';
import 'widgets/brigi_drone_logo.dart';

/// Animated startup screen (EF-84).
/// Keeps cold start fast (< 3 s per §8) and respects reduced-motion settings.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Total splash duration before transitioning to the next screen.
  static const Duration displayDuration = Duration(milliseconds: 2000);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = AnimationController(
      vsync: this,
      duration: SplashScreen.displayDuration,
    );

    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );

    _scaleIn = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateNext();
      }
    });

    _controller.forward();
    // Préchargement non bloquant de l'annonce depuis Supabase / cache / défaut (EF-101).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(announcementProvider);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Specification §8: pause animations when the app goes to background.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (_controller.isAnimating) {
        _controller.stop(canceled: false);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (!_hasNavigated && !_controller.isCompleted) {
        _controller.forward();
      }
    }
  }

  void _navigateNext() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final now = ref.read(currentDateProvider)();
    final announcement =
        ref.read(announcementProvider).value ?? Announcement.fallback;
    final showBirthday = shouldShowBirthday(
      now,
      forceShow: kForceShowBirthday,
      enabled: announcement.enabled,
      month: announcement.month,
      day: announcement.day,
    );

    if (showBirthday) {
      context.go(AppRoutes.birthday);
      return;
    }

    // Machine à états (§4.3) : splash -> home si session ouverte, sinon auth.
    final isAuthenticated = ref.read(authControllerProvider).isAuthenticated;
    context.go(isAuthenticated ? AppRoutes.home : AppRoutes.auth);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final gradientColors = isDark
        ? const [AppColors.darkBackground, AppColors.darkSkyEnd]
        : const [AppColors.mintLight, AppColors.skyBlue];

    final progressColor =
        isDark ? AppColors.accentGreenDark : AppColors.forestGreen;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradientColors,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final opacity = _fadeIn.value.clamp(0.0, 1.0);
                final scale = reduceMotion ? 1.0 : _scaleIn.value;
                final rotorAngle =
                    reduceMotion ? 0.0 : _controller.value * math.pi * 10;

                return Column(
                  children: [
                    const Spacer(flex: 3),
                    Opacity(
                      opacity: opacity,
                      child: Transform.scale(
                        scale: scale,
                        child: Semantics(
                          label: AppStrings.appName,
                          image: true,
                          child: BrigiDroneLogo(
                            size: 168.r.clamp(128.0, 200.0),
                            rotorAngle: rotorAngle,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 28.h),
                    Opacity(
                      opacity: opacity,
                      child: Text(
                        AppStrings.appName,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Opacity(
                      opacity: opacity,
                      child: Text(
                        AppStrings.appTagline,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.forestGreen,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const Spacer(flex: 3),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 160.w),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.r),
                        child: LinearProgressIndicator(
                          value: _controller.value,
                          minHeight: 6.h.clamp(4.0, 8.0),
                          backgroundColor: (isDark
                                  ? AppColors.darkSurface
                                  : AppColors.white)
                              .withValues(alpha: 0.7),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(progressColor),
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      AppStrings.splashSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textPrimaryLight.withValues(alpha: 0.78),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 12.h),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
