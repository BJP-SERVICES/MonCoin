import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── SharedPreferences ──────────────────────────────────────────────
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be initialised in main()');
});

// ── Thème ──────────────────────────────────────────────────────────
/// false = light, true = dark
final themeModeProvider = StateProvider<bool>((ref) => false);

// ── Langue de l'application ('fr' ou 'en') ─────────────────────────
final appLanguageProvider = StateProvider<String>((ref) => 'fr');

// ── Session utilisateur (compatibilité Phase 1 — dérivée de authProvider)
/// Utilisé par MainShellScreen et les widgets Phase 1.
/// Phase 2+ : utiliser authProvider directement pour plus de granularité.
enum UserSessionState {
  loading,
  visitor,
  authenticated,
  suspended,
  banned,
}

/// Provider dérivé d'authProvider — maintenu pour compatibilité Phase 1.
/// Sera progressivement remplacé par isAuthenticatedProvider.
final userSessionStateProvider = StateProvider<UserSessionState>(
  (ref) => UserSessionState.loading,
);

// ── Connectivité ───────────────────────────────────────────────────
final isOnlineProvider = StateProvider<bool>((ref) => true);

// ── MOBI Lite (économie de données) ───────────────────────────────
final mobiLiteModeProvider = StateProvider<bool>((ref) => false);

// ── Filtre ville actif ─────────────────────────────────────────────
final selectedCityProvider = StateProvider<String?>((ref) => null);
