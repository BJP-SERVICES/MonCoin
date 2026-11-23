import 'user_profile.dart';

/// Modèle PlaceRating — représente une note et un avis attribué à un lieu
class PlaceRating {
  final String id;
  final String userId;
  final String placeId;
  final int rating;
  final String? reviewText;
  final DateTime createdAt;
  final DateTime updatedAt;
  final UserProfile? authorProfile;

  const PlaceRating({
    required this.id,
    required this.userId,
    required this.placeId,
    required this.rating,
    this.reviewText,
    required this.createdAt,
    required this.updatedAt,
    this.authorProfile,
  });

  factory PlaceRating.fromJson(Map<String, dynamic> json) {
    return PlaceRating(
      id:            json['id'] as String,
      userId:        json['user_id'] as String,
      placeId:       json['place_id'] as String,
      rating:        (json['rating'] as num).toInt(),
      reviewText:    json['review_text'] as String?,
      createdAt:     DateTime.parse(json['created_at'] as String),
      updatedAt:     DateTime.parse(json['updated_at'] as String),
      authorProfile: json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':          id,
      'user_id':     userId,
      'place_id':    placeId,
      'rating':      rating,
      if (reviewText != null) 'review_text': reviewText,
      'created_at':  createdAt.toIso8601String(),
      'updated_at':  updatedAt.toIso8601String(),
    };
  }

  PlaceRating copyWith({
    String? id,
    String? userId,
    String? placeId,
    int? rating,
    String? reviewText,
    DateTime? createdAt,
    DateTime? updatedAt,
    UserProfile? authorProfile,
  }) {
    return PlaceRating(
      id:            id ?? this.id,
      userId:        userId ?? this.userId,
      placeId:       placeId ?? this.placeId,
      rating:        rating ?? this.rating,
      reviewText:    reviewText ?? this.reviewText,
      createdAt:     createdAt ?? this.createdAt,
      updatedAt:     updatedAt ?? this.updatedAt,
      authorProfile: authorProfile ?? this.authorProfile,
    );
  }

  @override
  String toString() => 'PlaceRating(placeId: $placeId, rating: $rating, user: $userId)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceRating && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
