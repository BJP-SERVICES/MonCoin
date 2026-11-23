import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/post.dart';

/// Service gérant la récupération paginée du fil d'actualité MOBI.
class FeedService {
  FeedService._();
  static final FeedService instance = FeedService._();

  SupabaseClient get _client => Supabase.instance.client;

  /// Récupère une page de publications du fil d'actualité.
  Future<List<Post>> getFeedPosts({
    int limit = 10,
    int offset = 0,
    String? cityFilter,
    int? categoryIdFilter,
  }) async {
    if (!AppConfig.isConfigured) return [];

    try {
      var query = _client
          .from('posts')
          .select('*, profiles(*), post_media(*), categories(*)')
          .eq('is_published', true);

      if (cityFilter != null && cityFilter.trim().isNotEmpty) {
        query = query.eq('city', cityFilter.trim());
      }

      if (categoryIdFilter != null) {
        query = query.eq('category_id', categoryIdFilter);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1)
          .timeout(const Duration(seconds: 6));

      final list = response as List<dynamic>;
      if (list.isEmpty) return [];

      final rawPosts = list
          .map((p) => Map<String, dynamic>.from(p as Map))
          .toList();

      // Vérification des likes et favoris de l'utilisateur connecté
      final user = _client.auth.currentUser;
      final Set<String> likedIds = {};
      final Set<String> favoritedIds = {};

      if (user != null) {
        final postIds = rawPosts.map((p) => p['id'] as String).toList();

        try {
          final likesRes = await _client
              .from('likes')
              .select('post_id')
              .inFilter('post_id', postIds)
              .eq('user_id', user.id)
              .timeout(const Duration(seconds: 4));

          for (final row in likesRes as List<dynamic>) {
            likedIds.add(row['post_id'] as String);
          }

          final favsRes = await _client
              .from('favorites')
              .select('post_id')
              .inFilter('post_id', postIds)
              .eq('user_id', user.id)
              .timeout(const Duration(seconds: 4));

          for (final row in favsRes as List<dynamic>) {
            favoritedIds.add(row['post_id'] as String);
          }
        } catch (_) {
          // En cas d'erreur réseau ponctuelle sur les likes, on continue
        }
      }

      return rawPosts.map((json) {
        final id = json['id'] as String;
        json['is_liked'] = likedIds.contains(id);
        json['is_favorited'] = favoritedIds.contains(id);
        return Post.fromJson(json);
      }).toList();
    } catch (_) {
      return [];
    }
  }
}
