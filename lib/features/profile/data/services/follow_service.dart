import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/user_profile.dart';

/// Service gérant le système complet d'abonnements et de désabonnements sur MOBI.
class FollowService {
  FollowService._();
  static final FollowService instance = FollowService._();

  SupabaseClient? get _clientSafe {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // Cache mémoire des états de suivi (utile aussi en démo/offline)
  final Set<String> _localFollowing = <String>{};

  /// Vérifie si l'utilisateur connecté est abonné à [targetUserId].
  Future<bool> isFollowing(String targetUserId) async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) {
      return _localFollowing.contains(targetUserId);
    }

    final user = client.auth.currentUser;
    if (user == null) return false;
    if (user.id == targetUserId) return false;

    try {
      final res = await client
          .from('followers')
          .select('follower_id')
          .eq('follower_id', user.id)
          .eq('following_id', targetUserId)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      final following = res != null;
      if (following) {
        _localFollowing.add(targetUserId);
      } else {
        _localFollowing.remove(targetUserId);
      }
      return following;
    } catch (_) {
      return _localFollowing.contains(targetUserId);
    }
  }

  /// Bascule l'abonnement :
  /// - S'abonne si non abonné (retourne `true`)
  /// - Se désabonne si déjà abonné (retourne `false`)
  Future<bool> toggleFollow(String targetUserId) async {
    final client = _clientSafe;
    final user = client?.auth.currentUser;

    if (user != null && user.id == targetUserId) {
      throw Exception('Vous ne pouvez pas vous abonner à votre propre profil.');
    }

    if (client == null || !AppConfig.isConfigured || user == null) {
      // Mode local / démo
      if (_localFollowing.contains(targetUserId)) {
        _localFollowing.remove(targetUserId);
        return false;
      } else {
        _localFollowing.add(targetUserId);
        return true;
      }
    }

    // 1. Vérifier si la relation existe déjà
    final existing = await client
        .from('followers')
        .select('follower_id')
        .eq('follower_id', user.id)
        .eq('following_id', targetUserId)
        .maybeSingle();

    if (existing != null) {
      // Désabonnement
      await client
          .from('followers')
          .delete()
          .eq('follower_id', user.id)
          .eq('following_id', targetUserId);

      _localFollowing.remove(targetUserId);
      return false;
    } else {
      // Abonnement
      await client.from('followers').insert({
        'follower_id': user.id,
        'following_id': targetUserId,
      });

      _localFollowing.add(targetUserId);

      // Création d'une notification pour la personne suivie
      try {
        await client.from('notifications').insert({
          'user_id': targetUserId,
          'sender_id': user.id,
          'type': 'follow',
          'title': 'Nouvel abonné !',
          'body': 'Un membre MOBI s\'est abonné à votre profil.',
          'is_read': false,
        });
      } catch (_) {}

      return true;
    }
  }

  /// Récupère la liste des abonnés d'un utilisateur.
  Future<List<UserProfile>> getFollowers(String userId) async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) return [];

    try {
      final res = await client
          .from('followers')
          .select('follower_id, profiles!followers_follower_id_fkey(*)')
          .eq('following_id', userId)
          .timeout(const Duration(seconds: 5));

      final list = res as List<dynamic>;
      return list
          .where((item) => item['profiles'] != null)
          .map((item) => UserProfile.fromJson(
                Map<String, dynamic>.from(item['profiles'] as Map),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Récupère la liste des personnes suivies par un utilisateur.
  Future<List<UserProfile>> getFollowing(String userId) async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) return [];

    try {
      final res = await client
          .from('followers')
          .select('following_id, profiles!followers_following_id_fkey(*)')
          .eq('follower_id', userId)
          .timeout(const Duration(seconds: 5));

      final list = res as List<dynamic>;
      return list
          .where((item) => item['profiles'] != null)
          .map((item) => UserProfile.fromJson(
                Map<String, dynamic>.from(item['profiles'] as Map),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
