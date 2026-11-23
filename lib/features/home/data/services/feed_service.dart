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

      List<dynamic> list = [];
      try {
        final response = await query
            .order('created_at', ascending: false)
            .range(offset, offset + limit - 1)
            .timeout(const Duration(seconds: 6));
        list = response as List<dynamic>;
      } catch (_) {
        // En cas d'erreur de jointure PostgREST (ex: relation profiles non exposée),
        // récupération résiliente des posts avec médias et enrichissement dynamique des auteurs
        var fallbackQuery = _client
            .from('posts')
            .select('*, post_media(*)')
            .eq('is_published', true);

        if (cityFilter != null && cityFilter.trim().isNotEmpty) {
          fallbackQuery = fallbackQuery.eq('city', cityFilter.trim());
        }

        if (categoryIdFilter != null) {
          fallbackQuery = fallbackQuery.eq('category_id', categoryIdFilter);
        }

        final fallbackRes = await fallbackQuery
            .order('created_at', ascending: false)
            .range(offset, offset + limit - 1)
            .timeout(const Duration(seconds: 6));

        list = (fallbackRes as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        // Enrichissement des profils auteurs
        final userIds = list
            .map((p) => p['user_id'] as String?)
            .whereType<String>()
            .toSet()
            .toList();

        if (userIds.isNotEmpty) {
          try {
            final profilesRes = await _client
                .from('profiles')
                .select()
                .inFilter('id', userIds)
                .timeout(const Duration(seconds: 3));

            final profilesMap = {
              for (final p in profilesRes as List<dynamic>)
                (p as Map)['id'] as String: p
            };

            for (final item in list) {
              final uid = item['user_id'] as String?;
              if (uid != null && profilesMap.containsKey(uid)) {
                item['profiles'] = profilesMap[uid];
              }
            }
          } catch (_) {}
        }
      }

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
