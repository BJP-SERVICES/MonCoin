import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/user_profile.dart';

/// Service de gestion des profils MOBI.
/// Communique avec la table public.profiles via Supabase.
class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  SupabaseClient get _client => Supabase.instance.client;

  // ── Récupérer son propre profil ──────────────────────────────
  Future<UserProfile?> getMyProfile() async {
    if (!AppConfig.isConfigured) return null;
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;
      return await getProfileById(user.id);
    } catch (_) {
      return null;
    }
  }

  // ── Récupérer un profil par ID avec statistiques réelles ─────
  Future<UserProfile?> getProfileById(String userId) async {
    if (!AppConfig.isConfigured) return null;
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (response == null) return null;

      final json = Map<String, dynamic>.from(response as Map);

      // Calculer les statistiques réelles directement en parallèle depuis les tables
      try {
        final results = await Future.wait<dynamic>([
          _client
              .from('posts')
              .select('id')
              .eq('user_id', userId)
              .eq('is_published', true)
              .timeout(const Duration(seconds: 4)),
          _client
              .from('followers')
              .select('follower_id')
              .eq('following_id', userId)
              .timeout(const Duration(seconds: 4)),
          _client
              .from('followers')
              .select('following_id')
              .eq('follower_id', userId)
              .timeout(const Duration(seconds: 4)),
        ]);
        json['posts_count'] = (results[0] as List<dynamic>).length;
        json['followers_count'] = (results[1] as List<dynamic>).length;
        json['following_count'] = (results[2] as List<dynamic>).length;
      } catch (_) {
        json['posts_count'] ??= 0;
        json['followers_count'] ??= 0;
        json['following_count'] ??= 0;
      }

      return UserProfile.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  // ── Assurer l'existence du profil (Google Sign-In & Inscription) ──
  Future<UserProfile> ensureProfileExists(User user) async {
    final existing = await getProfileById(user.id);
    if (existing != null) return existing;

    final metadata = user.userMetadata ?? {};
    final fullName = (metadata['full_name'] ?? metadata['name'] ?? user.email?.split('@').first ?? 'Membre MOBI') as String;
    final avatar = (metadata['avatar_url'] ?? metadata['picture']) as String?;
    final cleanUid = user.id.replaceAll('-', '').substring(0, 8);
    final autoUsername = 'user_$cleanUid';

    try {
      final insertRes = await _client
          .from('profiles')
          .upsert({
            'id': user.id,
            'username': autoUsername,
            'display_name': fullName,
            'avatar_url': avatar,
            'city': '',
            'country': 'CM',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .select()
          .single()
          .timeout(const Duration(seconds: 4));

      return UserProfile.fromJson(Map<String, dynamic>.from(insertRes as Map));
    } catch (_) {
      // Fallback profil en mémoire
      return UserProfile(
        id: user.id,
        username: autoUsername,
        displayName: fullName,
        avatarUrl: avatar,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  // ── Récupérer un profil par username ─────────────────────────
  Future<UserProfile?> getProfileByUsername(String username) async {
    final response = await _client
        .from('profiles')
        .select()
        .eq('username', username.toLowerCase())
        .eq('is_active', true)
        .maybeSingle();

    if (response == null) return null;
    return UserProfile.fromJson(Map<String, dynamic>.from(response as Map));
  }

  // ── Mettre à jour son profil ─────────────────────────────────
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non authentifié.');

    final response = await _client
        .from('profiles')
        .update(profile.toUpdateJson())
        .eq('id', user.id)
        .select()
        .single();

    return UserProfile.fromJson(Map<String, dynamic>.from(response as Map));
  }

  // ── Configuration initiale du profil (après inscription) ─────
  /// Appelé depuis SetupProfileScreen après inscription.
  Future<UserProfile> setupProfile({
    required String username,
    required String displayName,
    String? city,
    String? bio,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non authentifié.');

    // Vérifier la disponibilité du username via RPC
    final available = await isUsernameAvailable(username);
    if (!available) {
      throw Exception("Ce nom d'utilisateur est déjà utilisé.");
    }

    final response = await _client
        .from('profiles')
        .update({
          'username':     username.trim(),
          'display_name': displayName.trim(),
          'city':         city?.trim() ?? '',
          'bio':          bio?.trim(),
          'updated_at':   DateTime.now().toIso8601String(),
        })
        .eq('id', user.id)
        .select()
        .single();

    return UserProfile.fromJson(Map<String, dynamic>.from(response as Map));
  }

  // ── Mettre à jour l'URL de l'avatar ──────────────────────────
  Future<void> updateAvatarUrl(String avatarUrl) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non authentifié.');

    await _client
        .from('profiles')
        .update({
          'avatar_url': avatarUrl,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', user.id);
  }

  // ── Upload de l'avatar ───────────────────────────────────────
  /// Téléverse l'image dans le bucket "avatars" et retourne l'URL publique.
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List fileBytes,
    required String fileExtension,
  }) async {
    final fileName = '$userId/avatar.$fileExtension';

    await _client.storage
        .from('avatars')
        .uploadBinary(
          fileName,
        fileBytes,
          fileOptions: FileOptions(
            contentType: 'image/${fileExtension == 'jpg' ? 'jpeg' : fileExtension}',
            upsert: true,
          ),
        );

    return _client.storage.from('avatars').getPublicUrl(fileName);
  }

  // ── Vérifier la disponibilité d'un username ──────────────────
  Future<bool> isUsernameAvailable(String username) async {
    final result = await _client
        .rpc('is_username_available', params: {'p_username': username.trim()});
    return result as bool? ?? false;
  }

  // ── Désactiver son compte ────────────────────────────────────
  Future<void> deactivateAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non authentifié.');

    await _client
        .from('profiles')
        .update({
          'is_active':  false,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', user.id);
  }
}
