import 'app_category.dart';
import 'post_media.dart';
import 'user_profile.dart';

/// Modèle Post — représente une publication MOBI avec ses interactions.
class Post {
  final String id;
  final String userId;
  final String? placeId;
  final String placeName;
  final String title;
  final String? description;
  final String city;
  final int? categoryId;
  final double? latitude;
  final double? longitude;
  final bool isPublished;
  final int viewsCount;
  final int likesCount;
  final int commentsCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Relations optionnelles (chargées lors des jointures)
  final UserProfile? author;
  final AppCategory? category;
  final List<PostMedia> media;

  // État de l'utilisateur connecté sur ce post
  final bool isLiked;
  final bool isFavorited;
  final bool allowDownload;

  const Post({
    required this.id,
    required this.userId,
    this.placeId,
    required this.placeName,
    required this.title,
    this.description,
    this.city = '',
    this.categoryId,
    this.latitude,
    this.longitude,
    this.isPublished = true,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.commentsCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.author,
    this.category,
    this.media = const [],
    this.isLiked = false,
    this.isFavorited = false,
    this.allowDownload = true,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id:            json['id'] as String,
      userId:        json['user_id'] as String,
      placeId:       json['place_id'] as String?,
      placeName:     json['place_name'] as String? ?? '',
      title:         json['title'] as String,
      description:   json['description'] as String?,
      city:          json['city'] as String? ?? '',
      categoryId:    json['category_id'] as int?,
      latitude:      (json['latitude'] as num?)?.toDouble(),
      longitude:     (json['longitude'] as num?)?.toDouble(),
      isPublished:   json['is_published'] as bool? ?? true,
      viewsCount:    json['views_count'] as int? ?? 0,
      likesCount:    json['likes_count'] as int? ?? 0,
      commentsCount: json['comments_count'] as int? ?? 0,
      createdAt:     DateTime.parse(json['created_at'] as String),
      updatedAt:     DateTime.parse(json['updated_at'] as String),
      author: json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
      category: json['categories'] != null
          ? AppCategory.fromJson(Map<String, dynamic>.from(json['categories'] as Map))
          : null,
      media: json['post_media'] != null
          ? (json['post_media'] as List<dynamic>)
              .map((m) => PostMedia.fromJson(Map<String, dynamic>.from(m as Map)))
              .toList()
          : const [],
      isLiked:       json['is_liked'] as bool? ?? false,
      isFavorited:   json['is_favorited'] as bool? ?? false,
      allowDownload: json['allow_download'] as bool? ?? true,
    );
  }

  /// Sérialisation complète pour le cache local hors connexion.
  Map<String, dynamic> toJson() {
    return {
      'id':             id,
      'user_id':        userId,
      if (placeId != null) 'place_id': placeId,
      'place_name':     placeName,
      'title':          title,
      if (description != null) 'description': description,
      'city':           city,
      if (categoryId != null) 'category_id': categoryId,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'is_published':   isPublished,
      'views_count':    viewsCount,
      'likes_count':    likesCount,
      'comments_count': commentsCount,
      'created_at':     createdAt.toIso8601String(),
      'updated_at':     updatedAt.toIso8601String(),
      'is_liked':       isLiked,
      'is_favorited':   isFavorited,
      'allow_download': allowDownload,
      if (author != null)   'profiles':   author!.toJson(),
      if (category != null) 'categories': category!.toJson(),
      'post_media': media.map((m) => m.toJson()).toList(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'user_id':     userId,
      if (placeId != null) 'place_id': placeId,
      'place_name':  placeName,
      'title':       title,
      if (description != null) 'description': description,
      'city':        city,
      if (categoryId != null) 'category_id': categoryId,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'is_published': isPublished,
    };
  }

  Post copyWith({
    String? title,
    String? description,
    String? placeName,
    String? city,
    int? categoryId,
    double? latitude,
    double? longitude,
    bool? isPublished,
    int? viewsCount,
    int? likesCount,
    int? commentsCount,
    List<PostMedia>? media,
    UserProfile? author,
    AppCategory? category,
    bool? isLiked,
    bool? isFavorited,
    bool? allowDownload,
  }) {
    return Post(
      id:            id,
      userId:        userId,
      placeId:       placeId,
      placeName:     placeName ?? this.placeName,
      title:         title ?? this.title,
      description:   description ?? this.description,
      city:          city ?? this.city,
      categoryId:    categoryId ?? this.categoryId,
      latitude:      latitude ?? this.latitude,
      longitude:     longitude ?? this.longitude,
      isPublished:   isPublished ?? this.isPublished,
      viewsCount:    viewsCount ?? this.viewsCount,
      likesCount:    likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      createdAt:     createdAt,
      updatedAt:     DateTime.now(),
      author:        author ?? this.author,
      category:      category ?? this.category,
      media:         media ?? this.media,
      isLiked:       isLiked ?? this.isLiked,
      isFavorited:   isFavorited ?? this.isFavorited,
      allowDownload: allowDownload ?? this.allowDownload,
    );
  }

  @override
  String toString() => 'Post(id: $id, title: $title, place: $placeName)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Post && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
