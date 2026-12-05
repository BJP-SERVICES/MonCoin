import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/app_category.dart';

/// Données de démonstration camerounaises pour le mode hors-ligne / initial
final List<Place> sampleCameroonPlaces = [
  Place(
    id: 'place-demo-1',
    name: 'Chutes de la Lobé',
    categoryId: 4, // Plage & Détente
    city: 'Kribi',
    address: 'Route de Campo, Kribi',
    latitude: 2.8833,
    longitude: 9.9000,
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
    updatedAt: DateTime.now(),
    postsCount: 12,
    coverImageUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800&q=80',
    category: const AppCategory(id: 4, slug: 'plages', nameFr: 'Plages & Détente', icon: 'beach_access', colorHex: '#10AC84', sortOrder: 3),
  ),
  Place(
    id: 'place-demo-2',
    name: 'Mont Fébé',
    categoryId: 8, // Loisirs / Nature
    city: 'Yaoundé',
    address: 'Sommet du Mont Fébé, Yaoundé',
    latitude: 3.9167,
    longitude: 11.5167,
    createdAt: DateTime.now().subtract(const Duration(days: 20)),
    updatedAt: DateTime.now(),
    postsCount: 8,
    coverImageUrl: 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=800&q=80',
    category: const AppCategory(id: 8, slug: 'nature', nameFr: 'Nature & Détente', icon: 'forest', colorHex: '#82E0AA', sortOrder: 9),
  ),
  Place(
    id: 'place-demo-3',
    name: 'La Chaumière Bonapriso',
    categoryId: 1, // Restaurant
    city: 'Douala',
    address: 'Rue Tokoto, Bonapriso, Douala',
    latitude: 4.0278,
    longitude: 9.6975,
    createdAt: DateTime.now().subtract(const Duration(days: 15)),
    updatedAt: DateTime.now(),
    postsCount: 19,
    coverImageUrl: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800&q=80',
    category: const AppCategory(id: 1, slug: 'restaurants', nameFr: 'Restaurant', icon: 'restaurant', colorHex: '#FF6B35', sortOrder: 1),
  ),
  Place(
    id: 'place-demo-4',
    name: 'Plage de Grand Batanga',
    categoryId: 4,
    city: 'Kribi',
    address: 'Grand Batanga, Sud-Kribi',
    latitude: 2.8625,
    longitude: 9.8821,
    createdAt: DateTime.now().subtract(const Duration(days: 10)),
    updatedAt: DateTime.now(),
    postsCount: 7,
    coverImageUrl: 'https://images.unsplash.com/photo-1519046904884-53103b34b206?w=800&q=80',
    category: const AppCategory(id: 4, slug: 'plages', nameFr: 'Plages & Détente', icon: 'beach_access', colorHex: '#10AC84', sortOrder: 3),
  ),
  Place(
    id: 'place-demo-5',
    name: 'Chutes de la Métché',
    categoryId: 8,
    city: 'Bafoussam',
    address: 'Axe Bafoussam - Bamenda, Ouest',
    latitude: 5.5167,
    longitude: 10.3500,
    createdAt: DateTime.now().subtract(const Duration(days: 5)),
    updatedAt: DateTime.now(),
    postsCount: 5,
    coverImageUrl: 'https://images.unsplash.com/photo-1432405972618-c60b0225b8f9?w=800&q=80',
    category: const AppCategory(id: 8, slug: 'nature', nameFr: 'Nature & Détente', icon: 'forest', colorHex: '#82E0AA', sortOrder: 9),
  ),
  Place(
    id: 'place-demo-6',
    name: 'Limbé Botanic Garden & Beach',
    categoryId: 4,
    city: 'Limbé',
    address: 'Down Beach, Limbé, Sud-Ouest',
    latitude: 4.0167,
    longitude: 9.2167,
    createdAt: DateTime.now().subtract(const Duration(days: 2)),
    updatedAt: DateTime.now(),
    postsCount: 14,
    coverImageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=800&q=80',
    category: const AppCategory(id: 4, slug: 'plages', nameFr: 'Plages & Détente', icon: 'beach_access', colorHex: '#10AC84', sortOrder: 3),
  ),
];

/// Résultat de la fiche détaillée d'un lieu
class PlaceDetails {
  final Place place;
  final List<Post> posts;

  const PlaceDetails({
    required this.place,
    required this.posts,
  });
}

/// Service gérant la recherche, l'exploration et les fiches des lieux MOBI.
class ExploreService {
  ExploreService._();
  static final ExploreService instance = ExploreService._();

  SupabaseClient get _client => Supabase.instance.client;

  /// Villes phares du Cameroun pour le filtrage rapide
  static const List<String> famousCities = [
    'Toutes',
    'Douala',
    'Yaoundé',
    'Kribi',
    'Bafoussam',
    'Limbé',
    'Garoua',
    'Bamenda',
  ];

  /// Photo par défaut haute définition adaptée à la catégorie et à la ville camerounaise
  static String getDefaultCoverForCategory({int? categoryId, String? city}) {
    final lowerCity = city?.toLowerCase() ?? '';
    if (lowerCity.contains('kribi') || lowerCity.contains('limb') || categoryId == 4) {
      // Plages & Détente (Kribi, Limbé)
      return 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800&q=80';
    }
    switch (categoryId) {
      case 1: // Restaurant
        return 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800&q=80';
      case 2: // Fast Food & Street Food
        return 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=800&q=80';
      case 3: // Café & Glacier
        return 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=800&q=80';
      case 4: // Plages & Détente
        return 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=800&q=80';
      case 5: // Hôtel & Hébergement
        return 'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=800&q=80';
      case 6: // Bar, Lounge & Sorties
        return 'https://images.unsplash.com/photo-1514933651103-005eec06c04b?w=800&q=80';
      case 7: // Culture, Art & Monuments
        return 'https://images.unsplash.com/photo-1518998053901-5348d3961a04?w=800&q=80';
      case 8: // Nature & Randonnée
      case 9: // Parcs & Réserves
        return 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=800&q=80';
      default:
        return 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?w=800&q=80';
    }
  }

  /// Récupère les lieux selon les critères de recherche et filtres
  Future<List<Place>> getPlaces({
    String? query,
    int? categoryId,
    String? city,
    int limit = 20,
    int offset = 0,
  }) async {
    if (!AppConfig.isConfigured) {
      return _filterSamplePlaces(query: query, categoryId: categoryId, city: city);
    }

    try {
      var dbQuery = _client
          .from('places')
          .select('*, categories(*)');

      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        dbQuery = dbQuery.ilike('city', '%${city.trim()}%');
      }

      if (categoryId != null && categoryId > 0) {
        dbQuery = dbQuery.eq('category_id', categoryId);
      }

      if (query != null && query.trim().isNotEmpty) {
        dbQuery = dbQuery.ilike('name', '%${query.trim()}%');
      }

      final response = await dbQuery
          .order('name', ascending: true)
          .range(offset, offset + limit - 1)
          .timeout(const Duration(seconds: 6));

      final list = response as List<dynamic>;
      if (list.isEmpty) {
        // Si la base est encore vide, afficher les lieux d'exemple
        if (offset == 0) {
          return _filterSamplePlaces(query: query, categoryId: categoryId, city: city);
        }
        return [];
      }

      final places = <Place>[];
      for (final item in list) {
        final json = Map<String, dynamic>.from(item as Map);
        final placeId = json['id'] as String;

        // Récupérer le nombre de publications et la photo de couverture
        try {
          final placeName = json['name'] as String? ?? '';
          final postsRes = await _client
              .from('posts')
              .select('id, post_media(*)')
              .or('place_id.eq.$placeId,place_name.ilike."$placeName"')
              .eq('is_published', true)
              .limit(1)
              .timeout(const Duration(seconds: 3));

          final postsList = postsRes as List<dynamic>;
          if (postsList.isNotEmpty) {
            json['posts_count'] = postsList.length;
            final firstPost = postsList.first as Map<String, dynamic>;
            final mediaList = firstPost['post_media'] as List<dynamic>?;
            if (mediaList != null && mediaList.isNotEmpty) {
              final firstMedia = mediaList.first as Map<String, dynamic>;
              json['cover_image_url'] = (firstMedia['thumbnail_url'] ?? firstMedia['url']) as String?;
            }
          }
        } catch (_) {}

        // Fallback photo haute définition authentique du Cameroun pour cette catégorie/ville
        if (json['cover_image_url'] == null) {
          json['cover_image_url'] = getDefaultCoverForCategory(
            categoryId: json['category_id'] as int?,
            city: json['city'] as String?,
          );
        }

        places.add(Place.fromJson(json));
      }

      return places;
    } catch (_) {
      return _filterSamplePlaces(query: query, categoryId: categoryId, city: city);
    }
  }

  /// Récupère la fiche détaillée d'un lieu avec toutes ses publications et médias
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    // Vérifier d'abord dans les lieux d'exemple (évite une requête UUID invalide)
    final sample = sampleCameroonPlaces.where((p) => p.id == placeId).firstOrNull;
    if (sample != null) {
      return PlaceDetails(place: sample, posts: []);
    }

    if (!AppConfig.isConfigured) {
      return null;
    }

    try {
      final placeRes = await _client
          .from('places')
          .select('*, categories(*)')
          .eq('id', placeId)
          .maybeSingle()
          .timeout(const Duration(seconds: 5));

      Map<String, dynamic> placeJson;

      if (placeRes == null) {
        // Tentative de récupération depuis la table posts pour éviter "Lieu introuvable"
        Map<String, dynamic>? dynamicPlaceMap;
        try {
          final postRes = await _client
              .from('posts')
              .select('*, post_media(*), categories(*)')
              .or('id.eq.$placeId,place_id.eq.$placeId')
              .limit(1)
              .maybeSingle();

          if (postRes != null) {
            final pMap = Map<String, dynamic>.from(postRes as Map);
            final placeName = pMap['place_name'] as String? ?? 'Lieu MOBI';
            final city = pMap['city'] as String? ?? 'Cameroun';
            final lat = (pMap['latitude'] as num?)?.toDouble();
            final lng = (pMap['longitude'] as num?)?.toDouble();
            final mediaList = pMap['post_media'] as List<dynamic>? ?? [];
            final cover = mediaList.isNotEmpty
                ? (mediaList.first['thumbnail_url'] ?? mediaList.first['url']) as String?
                : null;

            dynamicPlaceMap = {
              'id': placeId,
              'name': placeName,
              'city': city,
              'latitude': lat,
              'longitude': lng,
              'cover_image_url': cover ?? getDefaultCoverForCategory(city: city),
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
              if (pMap['categories'] != null) 'categories': pMap['categories'],
            };
          }
        } catch (_) {}

        if (dynamicPlaceMap != null) {
          placeJson = dynamicPlaceMap;
        } else if (sample != null) {
          return PlaceDetails(place: sample, posts: []);
        } else {
          return null;
        }
      } else {
        placeJson = Map<String, dynamic>.from(placeRes as Map);
      }

      final placeName = placeJson['name'] as String? ?? '';

      // Récupérer les publications liées à ce lieu de manière résiliente
      // (sans jointure directe profiles(*) qui échoue sous PostgREST PGRST200)
      List<dynamic> postsRaw = [];
      try {
        final postsRes = await _client
            .from('posts')
            .select('*, post_media(*), categories(*)')
            .or('place_id.eq.$placeId,place_name.ilike."$placeName"')
            .eq('is_published', true)
            .order('created_at', ascending: false)
            .timeout(const Duration(seconds: 5));
        postsRaw = postsRes as List<dynamic>;
      } catch (_) {}

      // Enrichissement des profils auteurs pour chaque post
      final userIds = postsRaw
          .map((p) => (p as Map)['user_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final profilesMap = <String, Map<String, dynamic>>{};
      if (userIds.isNotEmpty) {
        try {
          final profRes = await _client
              .from('profiles')
              .select('*')
              .filter('id', 'in', userIds)
              .timeout(const Duration(seconds: 4));
          for (final prof in profRes as List<dynamic>) {
            final pMap = Map<String, dynamic>.from(prof as Map);
            profilesMap[pMap['id'] as String] = pMap;
          }
        } catch (_) {}
      }

      final postsList = <Post>[];
      for (final item in postsRaw) {
        final pMap = Map<String, dynamic>.from(item as Map);
        final authorId = pMap['user_id'] as String?;
        if (authorId != null && profilesMap.containsKey(authorId)) {
          pMap['profiles'] = profilesMap[authorId];
        }
        try {
          postsList.add(Post.fromJson(pMap));
        } catch (_) {}
      }

      placeJson['posts_count'] = postsList.length;
      if (postsList.isNotEmpty && postsList.first.media.isNotEmpty) {
        final firstMedia = postsList.first.media.first;
        placeJson['cover_image_url'] = firstMedia.thumbnailUrl ?? firstMedia.url;
      } else if (placeJson['cover_image_url'] == null) {
        placeJson['cover_image_url'] = getDefaultCoverForCategory(
          categoryId: placeJson['category_id'] as int?,
          city: placeJson['city'] as String?,
        );
      }

      final place = Place.fromJson(placeJson);
      return PlaceDetails(place: place, posts: postsList);
    } catch (_) {
      if (sample != null) return PlaceDetails(place: sample, posts: []);
      return null;
    }
  }

  /// Filtre localement les données de démonstration
  List<Place> _filterSamplePlaces({
    String? query,
    int? categoryId,
    String? city,
  }) {
    return sampleCameroonPlaces.where((p) {
      if (city != null && city.trim().isNotEmpty && city.toLowerCase() != 'toutes') {
        if (!p.city.toLowerCase().contains(city.trim().toLowerCase())) return false;
      }
      if (categoryId != null && categoryId > 0) {
        if (p.categoryId != categoryId) return false;
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final matchName = p.name.toLowerCase().contains(q);
        final matchCity = p.city.toLowerCase().contains(q);
        final matchAddr = p.address?.toLowerCase().contains(q) ?? false;
        if (!matchName && !matchCity && !matchAddr) return false;
      }
      return true;
    }).toList();
  }
}
