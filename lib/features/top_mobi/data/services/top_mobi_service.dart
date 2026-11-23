import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/models/place_rating.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/post_media.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../explore/data/services/explore_service.dart';

/// Service gérant le classement TOP MOBI et le système de notation des lieux.
class TopMobiService {
  TopMobiService._();
  static final TopMobiService instance = TopMobiService._();

  SupabaseClient get _client => Supabase.instance.client;

  /// Récupère le classement des meilleurs lieux (TOP MOBI)
  Future<List<Place>> getTopPlaces({
    int? categoryId,
    String? city,
    int limit = 20,
  }) async {
    if (!AppConfig.isConfigured) {
      return _getSampleTopPlaces(categoryId: categoryId, city: city);
    }

    try {
      var query = _client
          .from('places')
          .select('*, categories(*)');

      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        query = query.ilike('city', '%${city.trim()}%');
      }

      if (categoryId != null && categoryId > 0) {
        query = query.eq('category_id', categoryId);
      }

      // Tri prioritaire : Note moyenne, puis nombre d'avis, puis date
      final response = await query
          .order('average_rating', ascending: false)
          .order('reviews_count', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 6));

      final list = response as List<dynamic>;
      if (list.isEmpty) {
        return _getSampleTopPlaces(categoryId: categoryId, city: city);
      }

      final places = <Place>[];
      for (final item in list) {
        final json = Map<String, dynamic>.from(item as Map);
        final placeId = json['id'] as String;

        // Récupérer photo de couverture si manquante
        try {
          final postsRes = await _client
              .from('posts')
              .select('id, post_media(*)')
              .eq('place_id', placeId)
              .eq('is_published', true)
              .limit(1)
              .timeout(const Duration(seconds: 3));

          final postsList = postsRes as List<dynamic>;
          if (postsList.isNotEmpty) {
            json['posts_count'] = postsList.length;
            final firstPost = postsList.first as Map<String, dynamic>;
            final mediaList = firstPost['post_media'] as List<dynamic>?;
            if (mediaList != null && mediaList.isNotEmpty) {
              json['cover_image_url'] = mediaList.first['url'];
            }
          }
        } catch (_) {}

        places.add(Place.fromJson(json));
      }

      return places;
    } catch (_) {
      return _getSampleTopPlaces(categoryId: categoryId, city: city);
    }
  }

  /// Récupère les avis et notes d'un lieu donné
  Future<List<PlaceRating>> getPlaceRatings(String placeId) async {
    if (!AppConfig.isConfigured) return [];

    try {
      final response = await _client
          .from('place_ratings')
          .select('*, profiles(*)')
          .eq('place_id', placeId)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 5));

      final list = response as List<dynamic>;
      return list
          .map((json) => PlaceRating.fromJson(Map<String, dynamic>.from(json as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Récupère la note laissée par l'utilisateur connecté sur un lieu
  Future<PlaceRating?> getUserRatingForPlace(String placeId) async {
    if (!AppConfig.isConfigured) return null;

    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final response = await _client
          .from('place_ratings')
          .select('*, profiles(*)')
          .eq('place_id', placeId)
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(const Duration(seconds: 4));

      if (response == null) return null;
      return PlaceRating.fromJson(Map<String, dynamic>.from(response as Map));
    } catch (_) {
      return null;
    }
  }

  /// Note un lieu ou met à jour sa note (1 à 5 étoiles)
  Future<PlaceRating> ratePlace({
    required String placeId,
    required int rating,
    String? reviewText,
  }) async {
    if (!AppConfig.isConfigured) {
      throw Exception('Supabase non configuré.');
    }

    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Vous devez être connecté pour noter un lieu.');
    }

    if (rating < 1 || rating > 5) {
      throw Exception('La note doit être comprise entre 1 et 5 étoiles.');
    }

    final data = {
      'user_id': user.id,
      'place_id': placeId,
      'rating': rating,
      'review_text': reviewText?.trim().isEmpty == true ? null : reviewText?.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    final response = await _client
        .from('place_ratings')
        .upsert(data, onConflict: 'user_id, place_id')
        .select('*, profiles(*)')
        .single();

    return PlaceRating.fromJson(Map<String, dynamic>.from(response as Map));
  }

  /// Récupère le classement des publications les plus populaires (TOP LIKES réels)
  /// Filtrables par ville (popularité locale) et par catégorie.
  Future<List<Post>> getTopPosts({
    String? city,
    int? categoryId,
    int limit = 20,
  }) async {
    if (!AppConfig.isConfigured) {
      return _getSampleTopPosts(city: city, categoryId: categoryId);
    }

    try {
      var query = _client
          .from('posts')
          .select('*, profiles(*), post_media(*), categories(*)')
          .eq('is_published', true);

      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        query = query.ilike('city', '%${city.trim()}%');
      }

      if (categoryId != null && categoryId > 0) {
        query = query.eq('category_id', categoryId);
      }

      List<dynamic> list = [];
      try {
        // Classement par nombre réel de likes (décroissant), puis vues
        final response = await query
            .order('likes_count', ascending: false)
            .order('views_count', ascending: false)
            .limit(limit)
            .timeout(const Duration(seconds: 6));
        list = response as List<dynamic>;
      } catch (_) {
        // Fallback sans jointure profiles directe si PostgREST n'a pas exposé la clé
        var fallbackQuery = _client
            .from('posts')
            .select('*, post_media(*), categories(*)')
            .eq('is_published', true);

        if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
          fallbackQuery = fallbackQuery.ilike('city', '%${city.trim()}%');
        }

        if (categoryId != null && categoryId > 0) {
          fallbackQuery = fallbackQuery.eq('category_id', categoryId);
        }

        final fallbackRes = await fallbackQuery
            .order('likes_count', ascending: false)
            .order('views_count', ascending: false)
            .limit(limit)
            .timeout(const Duration(seconds: 6));

        list = (fallbackRes as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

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

      if (list.isEmpty) {
        return _getSampleTopPosts(city: city, categoryId: categoryId);
      }

      final rawPosts = list
          .map((p) => Map<String, dynamic>.from(p as Map))
          .toList();

      // Vérifier les likes de l'utilisateur connecté
      final user = _client.auth.currentUser;
      final Set<String> likedIds = {};
      if (user != null) {
        final postIds = rawPosts.map((p) => p['id'] as String).toList();
        try {
          final likesRes = await _client
              .from('likes')
              .select('post_id')
              .inFilter('post_id', postIds)
              .eq('user_id', user.id)
              .timeout(const Duration(seconds: 3));

          for (final row in likesRes as List<dynamic>) {
            likedIds.add(row['post_id'] as String);
          }
        } catch (_) {}
      }

      return rawPosts.map((json) {
        final id = json['id'] as String;
        json['is_liked'] = likedIds.contains(id);
        return Post.fromJson(json);
      }).toList();
    } catch (_) {
      return _getSampleTopPosts(city: city, categoryId: categoryId);
    }
  }

  /// Publications démo triées par nombre de likes réels
  List<Post> _getSampleTopPosts({String? city, int? categoryId}) {
    final now = DateTime.now();
    final samplePosts = [
      Post(
        id: 'top-post-1',
        userId: 'u-samuel',
        placeName: 'Chutes de la Lobé',
        title: 'Coucher de soleil magique sur l\'océan et les chutes',
        description: 'L\'un des rares endroits au monde où un fleuve se jette directement dans l\'océan.',
        city: 'Kribi',
        categoryId: 4,
        likesCount: 248,
        viewsCount: 1420,
        commentsCount: 38,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 2)),
        author: UserProfile(
          id: 'u-samuel',
          username: 'samuel_etoo',
          displayName: 'Samuel E.',
          city: 'Douala',
          avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&q=80',
          createdAt: now,
          updatedAt: now,
        ),
        media: [
          PostMedia(
            id: 'm-1',
            postId: 'top-post-1',
            url: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800&q=80',
            mediaType: MediaType.image,
            sortOrder: 0,
            createdAt: now,
          ),
        ],
      ),
      Post(
        id: 'top-post-2',
        userId: 'u-carine',
        placeName: 'Mont Fébé & Panorama',
        title: 'La vue la plus impressionnante sur Yaoundé aux sept collines',
        description: 'Un air frais vivifiant et un restaurant gastronomique au sommet.',
        city: 'Yaoundé',
        categoryId: 1,
        likesCount: 195,
        viewsCount: 1105,
        commentsCount: 29,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
        author: UserProfile(
          id: 'u-carine',
          username: 'carine_mobi',
          displayName: 'Carine Ngo',
          city: 'Yaoundé',
          avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&q=80',
          createdAt: now,
          updatedAt: now,
        ),
        media: [
          PostMedia(
            id: 'm-2',
            postId: 'top-post-2',
            url: 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?w=800&q=80',
            mediaType: MediaType.image,
            sortOrder: 0,
            createdAt: now,
          ),
        ],
      ),
      Post(
        id: 'top-post-3',
        userId: 'u-marc',
        placeName: 'Le Carré Bonapriso',
        title: 'Meilleur Ndolé crevettes et ambiance live jazz du week-end',
        description: 'Service impeccable et saveurs authentiques du Littoral.',
        city: 'Douala',
        categoryId: 2,
        likesCount: 167,
        viewsCount: 940,
        commentsCount: 21,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 4)),
        author: UserProfile(
          id: 'u-marc',
          username: 'marc_douala',
          displayName: 'Marc A.',
          city: 'Douala',
          avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&q=80',
          createdAt: now,
          updatedAt: now,
        ),
        media: [
          PostMedia(
            id: 'm-3',
            postId: 'top-post-3',
            url: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=800&q=80',
            mediaType: MediaType.image,
            sortOrder: 0,
            createdAt: now,
          ),
        ],
      ),
      Post(
        id: 'top-post-4',
        userId: 'u-samuel',
        placeName: 'Plage de Grand Batanga',
        title: 'Balade à cheval sur le sable fin doré',
        description: 'Ambiance reposante loin de l\'agitation, poisson braisé à déguster sur place.',
        city: 'Kribi',
        categoryId: 4,
        likesCount: 142,
        viewsCount: 780,
        commentsCount: 17,
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 5)),
        author: UserProfile(
          id: 'u-samuel',
          username: 'samuel_etoo',
          displayName: 'Samuel E.',
          city: 'Douala',
          avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&q=80',
          createdAt: now,
          updatedAt: now,
        ),
        media: [
          PostMedia(
            id: 'm-4',
            postId: 'top-post-4',
            url: 'https://images.unsplash.com/photo-1510414842594-a61c69b5ae57?w=800&q=80',
            mediaType: MediaType.image,
            sortOrder: 0,
            createdAt: now,
          ),
        ],
      ),
      Post(
        id: 'top-post-5',
        userId: 'u-carine',
        placeName: 'Plage Noire de Limbé',
        title: 'Le sable volcanique unique face au Mont Cameroun',
        description: 'Une merveille géologique et des vagues rafraîchissantes.',
        city: 'Limbé',
        categoryId: 4,
        likesCount: 119,
        viewsCount: 650,
        commentsCount: 14,
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 6)),
        author: UserProfile(
          id: 'u-carine',
          username: 'carine_mobi',
          displayName: 'Carine Ngo',
          city: 'Yaoundé',
          avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&q=80',
          createdAt: now,
          updatedAt: now,
        ),
        media: [
          PostMedia(
            id: 'm-5',
            postId: 'top-post-5',
            url: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800&q=80',
            mediaType: MediaType.image,
            sortOrder: 0,
            createdAt: now,
          ),
        ],
      ),
    ];

    return samplePosts.where((p) {
      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        if (!p.city.toLowerCase().contains(city.trim().toLowerCase())) return false;
      }
      if (categoryId != null && categoryId > 0) {
        if (p.categoryId != categoryId) return false;
      }
      return true;
    }).toList();
  }

  /// Données de secours annotées avec notes pour le classement démo
  List<Place> _getSampleTopPlaces({int? categoryId, String? city}) {
    final ratedSamples = [
      sampleCameroonPlaces[0].copyWith(averageRating: 4.9, reviewsCount: 48), // Kribi
      sampleCameroonPlaces[1].copyWith(averageRating: 4.8, reviewsCount: 36), // Yaoundé
      sampleCameroonPlaces[2].copyWith(averageRating: 4.7, reviewsCount: 52), // Douala
      sampleCameroonPlaces[3].copyWith(averageRating: 4.6, reviewsCount: 22), // Kribi
      sampleCameroonPlaces[5].copyWith(averageRating: 4.5, reviewsCount: 31), // Limbé
      sampleCameroonPlaces[4].copyWith(averageRating: 4.4, reviewsCount: 15), // Bafoussam
    ];

    return ratedSamples.where((p) {
      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        if (!p.city.toLowerCase().contains(city.trim().toLowerCase())) return false;
      }
      if (categoryId != null && categoryId > 0) {
        if (p.categoryId != categoryId) return false;
      }
      return true;
    }).toList();
  }
}
