import 'app_category.dart';

/// Modèle Place — représente un lieu référencé dans MOBI.
class Place {
  final String id;
  final String name;
  final int? categoryId;
  final String city;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final AppCategory? category;
  final int postsCount;
  final String? coverImageUrl;
  final double averageRating;
  final int reviewsCount;

  const Place({
    required this.id,
    required this.name,
    this.categoryId,
    this.city = '',
    this.address,
    this.latitude,
    this.longitude,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.category,
    this.postsCount = 0,
    this.coverImageUrl,
    this.averageRating = 0.0,
    this.reviewsCount = 0,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id:            json['id'] as String,
      name:          json['name'] as String,
      categoryId:    json['category_id'] as int?,
      city:          json['city'] as String? ?? '',
      address:       json['address'] as String?,
      latitude:      (json['latitude'] as num?)?.toDouble(),
      longitude:     (json['longitude'] as num?)?.toDouble(),
      createdBy:     json['created_by'] as String?,
      createdAt:     DateTime.parse(json['created_at'] as String),
      updatedAt:     DateTime.parse(json['updated_at'] as String),
      category:      json['categories'] != null
          ? AppCategory.fromJson(Map<String, dynamic>.from(json['categories'] as Map))
          : null,
      postsCount:    json['posts_count'] as int? ?? 0,
      coverImageUrl: json['cover_image_url'] as String?,
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      reviewsCount:  json['reviews_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':             id,
      'name':           name,
      if (categoryId != null) 'category_id': categoryId,
      'city':           city,
      if (address != null) 'address': address,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (createdBy != null) 'created_by': createdBy,
      'created_at':     createdAt.toIso8601String(),
      'updated_at':     updatedAt.toIso8601String(),
      'average_rating': averageRating,
      'reviews_count':  reviewsCount,
      'posts_count':    postsCount,
      if (coverImageUrl != null) 'cover_image_url': coverImageUrl,
      if (category != null) 'categories': category!.toJson(),
    };
  }

  Place copyWith({
    String? id,
    String? name,
    int? categoryId,
    String? city,
    String? address,
    double? latitude,
    double? longitude,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    AppCategory? category,
    int? postsCount,
    String? coverImageUrl,
    double? averageRating,
    int? reviewsCount,
  }) {
    return Place(
      id:            id ?? this.id,
      name:          name ?? this.name,
      categoryId:    categoryId ?? this.categoryId,
      city:          city ?? this.city,
      address:       address ?? this.address,
      latitude:      latitude ?? this.latitude,
      longitude:     longitude ?? this.longitude,
      createdBy:     createdBy ?? this.createdBy,
      createdAt:     createdAt ?? this.createdAt,
      updatedAt:     updatedAt ?? this.updatedAt,
      category:      category ?? this.category,
      postsCount:    postsCount ?? this.postsCount,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      averageRating: averageRating ?? this.averageRating,
      reviewsCount:  reviewsCount ?? this.reviewsCount,
    );
  }

  @override
  String toString() => 'Place(id: $id, name: $name, city: $city)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Place && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
