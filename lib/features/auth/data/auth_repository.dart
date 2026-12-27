import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/user_profile.dart';
import '../domain/auth_validators.dart';

/// Résultat métier d'une opération d'authentification.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Accès aux services Supabase Auth et à la table `public.profiles`.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient? _client;

  bool get isAvailable => _client != null;

  User? get currentUser => _client?.auth.currentUser;

  Session? get currentSession => _client?.auth.currentSession;

  Stream<AuthState> get authStateChanges {
    final client = _client;
    if (client == null) {
      return const Stream<AuthState>.empty();
    }
    return client.auth.onAuthStateChange;
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw const AuthFailure(
        'Connexion Supabase non disponible. Vous pouvez continuer hors ligne.',
      );
    }
    return client;
  }

  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    try {
      final response = await client.auth
          .signInWithPassword(email: email.trim(), password: password)
          .timeout(const Duration(seconds: 10));
      final user = response.user;
      if (user == null) {
        throw const AuthFailure('Connexion impossible. Veuillez réessayer.');
      }
      return user;
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.message));
    } catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.toString()));
    }
  }

  /// Retourne `true` si la session est ouverte immédiatement, `false` si une
  /// confirmation par e-mail est requise par la configuration Supabase.
  Future<({User? user, bool needsEmailConfirmation})> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final client = _requireClient();
    try {
      final response = await client.auth
          .signUp(
            email: email.trim(),
            password: password,
            data: {'display_name': displayName.trim()},
          )
          .timeout(const Duration(seconds: 10));
      return (
        user: response.user,
        needsEmailConfirmation: response.session == null,
      );
    } on AuthException catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.message));
    } catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.toString()));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final client = _requireClient();
    try {
      await client.auth
          .resetPasswordForEmail(email.trim())
          .timeout(const Duration(seconds: 10));
    } on AuthException catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.message));
    } catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.toString()));
    }
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    try {
      await client.auth.signOut().timeout(const Duration(seconds: 8));
    } on AuthException catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.message));
    } catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.toString()));
    }
  }

  /// Récupère le profil dans `public.profiles` (avec repli sur les métadonnées).
  Future<UserProfile> fetchProfile(User user) async {
    final fallbackName = (user.userMetadata?['display_name'] as String?)
            ?.trim() ??
        (user.email?.split('@').first ?? 'Pilote');

    final client = _client;
    if (client == null) {
      return UserProfile(
        id: user.id,
        displayName: fallbackName,
        role: UserRole.student,
        email: user.email,
      );
    }

    try {
      final data = await client
          .from('profiles')
          .select('id, display_name, role, avatar_url')
          .eq('id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      if (data == null) {
        return UserProfile(
          id: user.id,
          displayName: fallbackName,
          role: UserRole.student,
          email: user.email,
        );
      }

      final profile = UserProfile.fromJson(data, email: user.email);
      if (profile.displayName.isEmpty) {
        return profile.copyWith(displayName: fallbackName);
      }
      return profile;
    } catch (_) {
      return UserProfile(
        id: user.id,
        displayName: fallbackName,
        role: UserRole.student,
        email: user.email,
      );
    }
  }

  Future<void> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    final client = _requireClient();
    try {
      await client
          .from('profiles')
          .update({'display_name': displayName.trim()})
          .eq('id', userId)
          .timeout(const Duration(seconds: 8));
    } on PostgrestException catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.message));
    } catch (e) {
      throw AuthFailure(AuthValidators.mapErrorToFrench(e.toString()));
    }
  }
}
