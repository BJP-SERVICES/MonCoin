import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/models/place_rating.dart';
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
