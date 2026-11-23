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
      return _filterSamplePlaces(query: query, categoryId: categoryId, city: city);
    }
  }

  /// Récupère la fiche détaillée d'un lieu avec toutes ses publications et médias
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    // Vérifier d'abord dans les lieux d'exemple
    final sample = sampleCameroonPlaces.where((p) => p.id == placeId).firstOrNull;

    if (!AppConfig.isConfigured) {
      if (sample != null) {
        return PlaceDetails(place: sample, posts: []);
      }
      return null;
    }

    try {
      final placeRes = await _client
          .from('places')
          .select('*, categories(*)')
          .eq('id', placeId)
          .maybeSingle()
          .timeout(const Duration(seconds: 5));

      if (placeRes == null) {
        // Tentative de récupération depuis la table posts pour éviter "Lieu introuvable"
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
                ? (mediaList.first['url'] ?? mediaList.first['thumbnail_url']) as String?
                : null;

            final dynamicPlace = Place(
              id: placeId,
              name: placeName,
              city: city,
              latitude: lat,
              longitude: lng,
              coverImageUrl: cover,
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
            return PlaceDetails(place: dynamicPlace, posts: []);
          }
        } catch (_) {}

        if (sample != null) return PlaceDetails(place: sample, posts: []);
        return null;
      }

      final placeJson = Map<String, dynamic>.from(placeRes as Map);

      // Récupérer les publications liées à ce lieu
      final postsRes = await _client
          .from('posts')
          .select('*, profiles(*), post_media(*), categories(*)')
          .eq('place_id', placeId)
          .eq('is_published', true)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 5));

      final postsList = (postsRes as List<dynamic>)
          .map((p) => Post.fromJson(Map<String, dynamic>.from(p as Map)))
          .toList();

      placeJson['posts_count'] = postsList.length;
      if (postsList.isNotEmpty && postsList.first.media.isNotEmpty) {
        placeJson['cover_image_url'] = postsList.first.media.first.url;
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
