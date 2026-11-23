import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/config/app_config.dart';

/// Service d'authentification MOBI.
/// Communique directement avec Supabase Auth — aucune simulation.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Client Supabase singleton.
  SupabaseClient get _client => Supabase.instance.client;

  // ── Connexion e-mail / mot de passe ─────────────────────────
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // ── Inscription e-mail / mot de passe ────────────────────────
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: 'mobi://auth/callback',
    );
  }

  // ── Connexion avec Google ────────────────────────────────────
  /// Supporte à la fois Google Sign-In natif (idToken) et OAuth Browser fallback.
  Future<AuthResponse?> signInWithGoogle() async {
    final webClientId = AppConfig.googleWebClientId;

    try {
      final googleSignIn = GoogleSignIn(
        clientId: kIsWeb && webClientId.isNotEmpty ? webClientId : null,
        serverClientId: webClientId.isNotEmpty ? webClientId : null,
        scopes: ['email', 'profile'],
      );

      final account = await googleSignIn.signIn();
      if (account == null) return null; // L'utilisateur a volontairement annulé

      final auth = await account.authentication;
      final idToken = auth.idToken;

      if (idToken != null) {
        return await _client.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: auth.accessToken,
        );
      }
    } catch (e) {
      debugPrint('Google Sign-In direct error: $e');
    }

    // Tentative via le flux OAuth Supabase standard
    try {
      // En mode Web, rediriger explicitement vers l'URL du site en cours
      final redirectUrl = kIsWeb ? '${Uri.base.origin}/' : 'mobi://auth/callback';
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUrl,
      );
    } on AuthException catch (e) {
      if (e.message.contains('missing OAuth secret')) {
        throw const AuthException(
          'Configuration Google requise : ajoutez le "Client Secret" Google dans votre Dashboard Supabase (Authentication > Providers > Google) pour autoriser la connexion sur Chrome.',
        );
      }
      rethrow;
    }
    return null;
  }

  // ── Réinitialisation du mot de passe ────────────────────────
  Future<void> resetPassword(String email) async {
    final redirectUrl = kIsWeb ? '${Uri.base.origin}/' : 'mobi://auth/reset-password';
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: redirectUrl,
    );
  }

  // ── Mise à jour du mot de passe (après reset) ────────────────
  Future<UserResponse> updatePassword(String newPassword) async {
    return _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  // ── Renvoyer l'e-mail de vérification ────────────────────────
  Future<void> resendVerificationEmail(String email) async {
    await _client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
    );
  }

  // ── Déconnexion ──────────────────────────────────────────────
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // ── Session courante ─────────────────────────────────────────
  Session? get currentSession {
    if (!AppConfig.isConfigured) return null;
    try {
      return _client.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  User? get currentUser {
    if (!AppConfig.isConfigured) return null;
    try {
      return _client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get isAuthenticated => currentUser != null;

  // ── Stream des changements d'état d'authentification ─────────
  Stream<AuthState> get authStateChanges {
    if (!AppConfig.isConfigured) return const Stream.empty();
    try {
      return _client.auth.onAuthStateChange;
    } catch (_) {
      return const Stream.empty();
    }
  }
}
