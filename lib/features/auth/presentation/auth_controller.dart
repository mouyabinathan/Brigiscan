import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/theme_controller.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/remote/supabase_service.dart';
import '../data/auth_repository.dart';

const String _kCachedNameKey = 'cached_profile_name';
const String _kCachedRoleKey = 'cached_profile_role';

/// État d'authentification exposé à l'interface.
class AuthStateData {
  const AuthStateData({
    this.profile,
    this.isOfflineGuest = false,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final UserProfile? profile;
  final bool isOfflineGuest;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  bool get isAuthenticated => profile != null && !isOfflineGuest;
  bool get canAccessHome => isAuthenticated || isOfflineGuest;

  AuthStateData copyWith({
    UserProfile? profile,
    bool clearProfile = false,
    bool? isOfflineGuest,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthStateData(
      profile: clearProfile ? null : (profile ?? this.profile),
      isOfflineGuest: isOfflineGuest ?? this.isOfflineGuest,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthRepository(client);
});

class AuthController extends Notifier<AuthStateData> {
  StreamSubscription<AuthState>? _authSub;

  @override
  AuthStateData build() {
    final repo = ref.watch(authRepositoryProvider);

    _authSub?.cancel();
    _authSub = repo.authStateChanges.listen((authState) {
      final user = authState.session?.user;
      if (user == null) {
        if (!state.isOfflineGuest) {
          state = const AuthStateData();
        }
      } else {
        unawaited(_loadProfile(user));
      }
    });

    ref.onDispose(() {
      _authSub?.cancel();
    });

    final currentUser = repo.currentUser;
    if (currentUser != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final cachedName = prefs.getString(_kCachedNameKey) ??
          (currentUser.userMetadata?['display_name'] as String?) ??
          (currentUser.email?.split('@').first ?? 'Pilote');
      final cachedRole = UserRole.fromDb(prefs.getString(_kCachedRoleKey));

      unawaited(_loadProfile(currentUser));

      return AuthStateData(
        profile: UserProfile(
          id: currentUser.id,
          displayName: cachedName,
          role: cachedRole,
          email: currentUser.email,
        ),
      );
    }

    return const AuthStateData();
  }

  Future<void> _loadProfile(User user) async {
    final repo = ref.read(authRepositoryProvider);
    final profile = await repo.fetchProfile(user);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_kCachedNameKey, profile.displayName);
    await prefs.setString(_kCachedRoleKey, profile.role.dbValue);

    state = state.copyWith(
      profile: profile,
      isOfflineGuest: false,
      isLoading: false,
    );
  }

  void clearMessages() {
    if (state.errorMessage != null || state.infoMessage != null) {
      state = state.copyWith(clearError: true, clearInfo: true);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.signIn(email: email, password: password);
      await _loadProfile(user);
      return true;
    } on AuthFailure catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final result = await repo.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );

      if (result.needsEmailConfirmation) {
        state = state.copyWith(
          isLoading: false,
          infoMessage:
              'Compte créé ! Vérifiez votre boîte e-mail pour confirmer votre adresse avant de vous connecter.',
        );
        return false;
      }

      if (result.user != null) {
        await _loadProfile(result.user!);
        return true;
      }

      state = state.copyWith(isLoading: false);
      return false;
    } on AuthFailure catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.sendPasswordResetEmail(email);
      state = state.copyWith(
        isLoading: false,
        infoMessage:
            'Si un compte existe avec cette adresse, un lien de réinitialisation a été envoyé.',
      );
      return true;
    } on AuthFailure catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  /// Permet de tester/voler hors ligne si le réseau ou Supabase est indisponible (§2.1 / §8).
  void continueOffline() {
    state = const AuthStateData(
      profile: UserProfile(
        id: 'offline-guest',
        displayName: 'Pilote hors ligne',
        role: UserRole.student,
      ),
      isOfflineGuest: true,
    );
  }

  Future<bool> updateDisplayName(String displayName) async {
    final current = state.profile;
    if (current == null) return false;

    if (state.isOfflineGuest) {
      state = state.copyWith(
        profile: current.copyWith(displayName: displayName.trim()),
        infoMessage: 'Nom mis à jour localement (mode hors ligne).',
      );
      return true;
    }

    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.updateDisplayName(
        userId: current.id,
        displayName: displayName,
      );
      final updated = current.copyWith(displayName: displayName.trim());
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_kCachedNameKey, updated.displayName);

      state = state.copyWith(
        profile: updated,
        isLoading: false,
        infoMessage: 'Profil mis à jour avec succès.',
      );
      return true;
    } on AuthFailure catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      if (!state.isOfflineGuest) {
        final repo = ref.read(authRepositoryProvider);
        await repo.signOut();
      }
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.remove(_kCachedNameKey);
      await prefs.remove(_kCachedRoleKey);
    } catch (_) {
      // On déconnecte toujours la session locale même en cas d'erreur réseau.
    } finally {
      state = const AuthStateData();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthStateData>(
  AuthController.new,
);
