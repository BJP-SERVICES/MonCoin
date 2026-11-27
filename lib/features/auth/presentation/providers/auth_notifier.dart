import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/user_profile.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/profile_service.dart';

// ============================================================
// État de l'authentification MOBI
// ============================================================

enum MobiAuthStatus {
  loading,         // Vérification de la session en cours
  visitor,         // Aucun utilisateur connecté
  needsSetup,      // Connecté mais profil non configuré
  authenticated,   // Connecté et profil complet
  suspended,       // Compte suspendu
  banned,          // Compte banni
}

class MobiAuthState {
  final MobiAuthStatus status;
  final supabase.User? supabaseUser;
  final UserProfile? profile;
  final String? error;

  const MobiAuthState({
    required this.status,
    this.supabaseUser,
    this.profile,
    this.error,
  });

  const MobiAuthState.loading()
      : status = MobiAuthStatus.loading,
        supabaseUser = null,
        profile = null,
        error = null;

  const MobiAuthState.visitor()
      : status = MobiAuthStatus.visitor,
        supabaseUser = null,
        profile = null,
        error = null;

  bool get isAuthenticated => status == MobiAuthStatus.authenticated;
  bool get isVisitor       => status == MobiAuthStatus.visitor;
  bool get isLoading       => status == MobiAuthStatus.loading;
  bool get needsProfileSetup => status == MobiAuthStatus.needsSetup;
  bool get hasError        => error != null;

  MobiAuthState copyWith({
    MobiAuthStatus? status,
    supabase.User? supabaseUser,
    UserProfile? profile,
    String? error,
  }) {
    return MobiAuthState(
      status:        status       ?? this.status,
      supabaseUser:  supabaseUser ?? this.supabaseUser,
      profile:       profile      ?? this.profile,
      error:         error,
    );
  }

  @override
  String toString() => 'MobiAuthState(status: $status, user: ${profile?.username})';
}


// ============================================================
// Notifier — gestion du cycle de vie de l'authentification
// ============================================================

class AuthNotifier extends AsyncNotifier<MobiAuthState> {
  late final AuthService    _authService;
  late final ProfileService _profileService;
  StreamSubscription<supabase.AuthState>? _authSubscription;

  @override
  Future<MobiAuthState> build() async {
    // Si Supabase n'est pas configuré, mode visiteur immédiat sans délai
    if (!AppConfig.isConfigured) {
      return const MobiAuthState.visitor();
    }

    try {
      _authService    = AuthService.instance;
      _profileService = ProfileService.instance;

      // Écouter les changements d'état Supabase Auth en temps réel
      _authSubscription?.cancel();
      _authSubscription = _authService.authStateChanges.listen(
        _onAuthStateChanged,
        onError: (e) => state = AsyncData(
          MobiAuthState(
            status: MobiAuthStatus.visitor,
            error:  e.toString(),
          ),
        ),
      );

      // S'assurer que le subscription est annulé quand le provider est détruit
      ref.onDispose(() => _authSubscription?.cancel());

      // Vérifier la session courante avec un timeout strict pour ne jamais figer le splash
      return await _resolveCurrentSession().timeout(
        const Duration(seconds: 4),
        onTimeout: () => const MobiAuthState.visitor(),
      );
    } catch (e) {
      return MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  e.toString(),
      );
    }
  }

  // ── Résoudre la session au démarrage ────────────────────────
  Future<MobiAuthState> _resolveCurrentSession() async {
    if (!AppConfig.isConfigured) return const MobiAuthState.visitor();
    try {
      final user = _authService.currentUser;
      if (user == null) return const MobiAuthState.visitor();
      return await _buildAuthState(user);
    } catch (_) {
      return const MobiAuthState.visitor();
    }
  }

  // ── Réagir aux changements d'état Supabase ─────────────────
  void _onAuthStateChanged(supabase.AuthState event) async {
    final user = event.session?.user;
    if (user == null) {
      state = const AsyncData(MobiAuthState.visitor());
      return;
    }
    try {
      final newState = await _buildAuthState(user).timeout(
        const Duration(seconds: 5),
        onTimeout: () => _fallbackAuthState(user),
      );
      state = AsyncData(newState);
    } catch (_) {
      state = AsyncData(_fallbackAuthState(user));
    }
  }

  MobiAuthState _fallbackAuthState(supabase.User user) {
    final metadata = user.userMetadata ?? {};
    final fullName = (metadata['full_name'] ?? metadata['name'] ?? user.email?.split('@').first ?? 'Membre MOBI') as String;
    final avatar = (metadata['avatar_url'] ?? metadata['picture']) as String?;
    final cleanUid = user.id.replaceAll('-', '');
    final shortUid = cleanUid.length >= 8 ? cleanUid.substring(0, 8) : cleanUid;
    final fallbackProfile = UserProfile(
      id: user.id,
      username: 'user_$shortUid',
      displayName: fullName,
      avatarUrl: avatar,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return MobiAuthState(
      status: MobiAuthStatus.authenticated,
      supabaseUser: user,
      profile: fallbackProfile,
    );
  }

  // ── Construire l'état depuis un utilisateur Supabase ─────────
  Future<MobiAuthState> _buildAuthState(supabase.User user) async {
    try {
      var profile = await _profileService.getProfileById(user.id).timeout(
        const Duration(seconds: 4),
        onTimeout: () => null,
      );

      // Si le profil n'existe pas encore (ex: premier sign-in Google), on le crée
      profile ??= await _profileService.ensureProfileExists(user);

      if (!profile.isSetupComplete) {
        return MobiAuthState(
          status:       MobiAuthStatus.needsSetup,
          supabaseUser: user,
          profile:      profile,
        );
      }

      if (!profile.isActive) {
        return MobiAuthState(
          status:       MobiAuthStatus.suspended,
          supabaseUser: user,
          profile:      profile,
        );
      }

      return MobiAuthState(
        status:       MobiAuthStatus.authenticated,
        supabaseUser: user,
        profile:      profile,
      );
    } catch (e) {
      // Si l'utilisateur est authentifié avec Supabase, ne jamais le rétrograder en visiteur !
      final fallback = await _profileService.ensureProfileExists(user);
      return MobiAuthState(
        status:       MobiAuthStatus.authenticated,
        supabaseUser: user,
        profile:      fallback,
      );
    }
  }

  // ── Connexion e-mail ─────────────────────────────────────────
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final response = await _authService.signInWithEmail(
        email:    email,
        password: password,
      );
      if (response.user != null) {
        final authState = await _buildAuthState(response.user!);
        state = AsyncData(authState);
      } else {
        const errorMsg = 'Identifiants incorrects ou compte introuvable.';
        state = const AsyncData(MobiAuthState(
          status: MobiAuthStatus.visitor,
          error:  errorMsg,
        ));
        throw const AuthException(errorMsg);
      }
    } on AuthException catch (e) {
      final translated = _translateAuthError(e.message);
      state = AsyncData(MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  translated,
      ));
      rethrow;
    } catch (e) {
      const errorMsg = 'Erreur de connexion. Vérifiez votre connexion Internet.';
      state = const AsyncData(MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  errorMsg,
      ));
      rethrow;
    }
  }

  // ── Inscription e-mail ───────────────────────────────────────
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    try {
      final response = await _authService.signUpWithEmail(
        email:    email,
        password: password,
      );

      if (response.user != null) {
        // Si l'e-mail est déjà confirmé (cas Google/Magic Link), aller direct
        if (response.session != null) {
          final authState = await _buildAuthState(response.user!);
          state = AsyncData(authState);
          return true;
        }
        // Sinon, e-mail de confirmation envoyé
        state = const AsyncData(MobiAuthState.visitor());
        return true;
      }
      state = const AsyncData(MobiAuthState.visitor());
      return false;
    } on AuthException catch (e) {
      state = AsyncData(MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  _translateAuthError(e.message),
      ));
      rethrow;
    } catch (e) {
      state = AsyncData(MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  "Erreur d'inscription. Vérifiez votre connexion Internet.",
      ));
      rethrow;
    }
  }

  // ── Connexion Google ─────────────────────────────────────────
  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final response = await _authService.signInWithGoogle();
      final user = response?.user ?? _authService.currentUser;
      if (user != null) {
        final authState = await _buildAuthState(user);
        state = AsyncData(authState);
      } else {
        // Si flux OAuth redirigé ou session en cours
        final currentUser = _authService.currentUser;
        if (currentUser != null) {
          final authState = await _buildAuthState(currentUser);
          state = AsyncData(authState);
        } else {
          state = const AsyncData(MobiAuthState.visitor());
        }
      }
    } on AuthException catch (e) {
      state = AsyncData(MobiAuthState(
        status: MobiAuthStatus.visitor,
        error:  _translateAuthError(e.message),
      ));
      rethrow;
    } catch (e) {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        final authState = await _buildAuthState(currentUser);
        state = AsyncData(authState);
      } else {
        state = const AsyncData(MobiAuthState.visitor());
      }
    }
  }

  // ── Réinitialisation du mot de passe ────────────────────────
  Future<void> resetPassword(String email) async {
    await _authService.resetPassword(email);
  }

  // ── Vérification du code OTP de récupération ─────────────────
  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    final response = await _authService.verifyRecoveryOtp(
      email: email,
      token: token,
    );
    if (response.user != null) {
      final authState = await _buildAuthState(response.user!);
      state = AsyncData(authState);
    }
  }

  // ── Mise à jour du mot de passe (après validation OTP) ───────
  Future<void> updatePassword(String newPassword) async {
    await _authService.updatePassword(newPassword);
  }

  // ── Changement de mot de passe (depuis les paramètres) ───────
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  // ── Déconnexion ──────────────────────────────────────────────
  Future<void> signOut() async {
    await _authService.signOut();
    state = const AsyncData(MobiAuthState.visitor());
  }

  // ── Mise à jour du profil ────────────────────────────────────
  Future<void> refreshProfile() async {
    final user = _authService.currentUser;
    if (user == null) return;
    final newState = await _buildAuthState(user);
    state = AsyncData(newState);
  }

  // ── Mettre à jour l'état avec un profil modifié ──────────────
  void updateLocalProfile(UserProfile updatedProfile) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      status:  MobiAuthStatus.authenticated,
      profile: updatedProfile,
    ));
  }

  // ── Traduction des erreurs Supabase Auth en français ─────────
  String _translateAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid credentials') ||
        lower.contains('invalid_credentials') ||
        lower.contains('invalid_grant')) {
      return 'Adresse e-mail ou mot de passe incorrect.';
    }
    if (lower.contains('user not found') ||
        lower.contains('user_not_found') ||
        lower.contains('no user found') ||
        lower.contains('does not exist')) {
      return "Ce compte n'existe pas. Veuillez vérifier l'e-mail ou créer un compte.";
    }
    if (lower.contains('missing oauth secret')) {
      return 'Configuration Google requise : le "Client Secret" Google doit être renseigné dans le Dashboard Supabase (Authentication > Providers > Google).';
    }
    if (lower.contains('email already') ||
        lower.contains('user already registered')) {
      return 'Cette adresse e-mail est déjà associée à un compte existant.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Veuillez confirmer votre adresse e-mail en cliquant sur le lien reçu.';
    }
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Trop de tentatives infructueuses. Veuillez patienter quelques minutes.';
    }
    if (lower.contains('network') || lower.contains('socketexception') || lower.contains('failed host lookup')) {
      return 'Problème de connexion. Vérifiez votre réseau Internet.';
    }
    if (lower.contains('weak password') || lower.contains('password should be')) {
      return 'Le mot de passe doit comporter au moins 8 caractères.';
    }
    return message;
  }
}
