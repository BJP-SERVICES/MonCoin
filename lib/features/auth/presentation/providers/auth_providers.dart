import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../../shared/models/app_category.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/profile_service.dart';
import 'auth_notifier.dart';

// ============================================================
// Provider principal d'authentification
// ============================================================

final authProvider = AsyncNotifierProvider<AuthNotifier, MobiAuthState>(
  AuthNotifier.new,
);

// ── Raccourcis dérivés ──────────────────────────────────────

/// État rapide de la session (compatible avec Phase 1).
final authStatusProvider = Provider<MobiAuthStatus>((ref) {
  return ref.watch(authProvider).when(
    data: (state) => state.status,
    loading: () => MobiAuthStatus.loading,
    error: (_, __) => MobiAuthStatus.visitor,
  );
});

/// Profil de l'utilisateur connecté (null si visiteur).
final currentProfileProvider = Provider<UserProfile?>((ref) {
  return ref.watch(authProvider).maybeWhen(
    data: (state) => state.profile,
    orElse: () => null,
  );
});

/// Utilisateur Supabase brut (null si visiteur).
final currentSupabaseUserProvider = Provider<User?>((ref) {
  return ref.watch(authProvider).maybeWhen(
    data: (state) => state.supabaseUser,
    orElse: () => null,
  );
});

/// True si l'utilisateur est authentifié avec profil complet.
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStatusProvider) == MobiAuthStatus.authenticated;
});

/// True si l'utilisateur est un visiteur.
final isVisitorProvider = Provider<bool>((ref) {
  final status = ref.watch(authStatusProvider);
  return status == MobiAuthStatus.visitor || status == MobiAuthStatus.loading;
});


// ============================================================
// Provider des catégories (données de référence)
// ============================================================

const List<AppCategory> _defaultCategories = [
  AppCategory(id: 1, slug: 'restaurants', nameFr: 'Restaurants & Gastronomie', icon: 'restaurant', colorHex: '#FF6B35', sortOrder: 1),
  AppCategory(id: 2, slug: 'hotels', nameFr: 'Hôtels & Hébergements', icon: 'hotel', colorHex: '#2E86DE', sortOrder: 2),
  AppCategory(id: 3, slug: 'plages', nameFr: 'Plages & Détente', icon: 'beach_access', colorHex: '#10AC84', sortOrder: 3),
  AppCategory(id: 4, slug: 'loisirs', nameFr: 'Loisirs & Activités', icon: 'attractions', colorHex: '#F368E0', sortOrder: 4),
  AppCategory(id: 5, slug: 'culture', nameFr: 'Culture & Patrimoine', icon: 'museum', colorHex: '#FF9F43', sortOrder: 5),
  AppCategory(id: 6, slug: 'vie-nocturne', nameFr: 'Vie nocturne & Bars', icon: 'nightlife', colorHex: '#5f27cd', sortOrder: 6),
];

final categoriesProvider = FutureProvider<List<AppCategory>>((ref) async {
  if (!AppConfig.isConfigured) {
    return _defaultCategories;
  }
  try {
    final client = Supabase.instance.client;
    final response = await client
        .from('categories')
        .select()
        .eq('is_active', true)
        .order('sort_order')
        .timeout(const Duration(seconds: 4));

    final list = response as List<dynamic>;
    if (list.isEmpty) return _defaultCategories;
    return list
        .map((json) => AppCategory.fromJson(Map<String, dynamic>.from(json as Map)))
        .toList();
  } catch (_) {
    return _defaultCategories;
  }
});


// ============================================================
// Provider de vérification username (debounced)
// ============================================================

final usernameAvailabilityProvider =
    FutureProvider.family<bool, String>((ref, username) async {
  if (username.length < 3) return true;
  return ProfileService.instance.isUsernameAvailable(username);
});


// ============================================================
// Provider d'accès direct aux services (injection de dépendances)
// ============================================================

final authServiceProvider = Provider<AuthService>((_) => AuthService.instance);
final profileServiceProvider = Provider<ProfileService>((_) => ProfileService.instance);
