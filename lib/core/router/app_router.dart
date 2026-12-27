import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_screen.dart';
import '../../features/birthday/presentation/birthday_screen.dart';
import '../../features/drone_selection/presentation/drone_selection_screen.dart';
import '../../features/flight/presentation/flight_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/profile_screen.dart';
import '../../features/preflight/presentation/preflight_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../constants/app_routes.dart';

/// Main GoRouter configuration.
/// Auth and birthday date redirects will be plugged in during later steps.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.birthday,
        builder: (context, state) => const BirthdayScreen(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.droneSelection,
        builder: (context, state) => const DroneSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.preflight,
        builder: (context, state) => const PreflightScreen(),
      ),
      GoRoute(
        path: AppRoutes.flight,
        builder: (context, state) => const FlightScreen(),
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const HistoryScreen(),
      ),
    ],
  );
});
