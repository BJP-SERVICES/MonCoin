enum MediaType {
  image,
  video;

  static MediaType fromString(String val) {
    return val.toLowerCase() == 'video' ? MediaType.video : MediaType.image;
  }

  String toDbString() => name;
}

/// Modèle PostMedia — représente une photo ou vidéo liée à une publication.
class PostMedia {
  final String id;
  final String postId;
  final MediaType mediaType;
  final String url;
  final String? thumbnailUrl;
  final int? width;
  final int? height;
  final int? durationSeconds;
  final int? fileSizeBytes;
  final int sortOrder;
  final DateTime createdAt;

  const PostMedia({
    required this.id,
    required this.postId,
    required this.mediaType,
    required this.url,
    this.thumbnailUrl,
    this.width,
    this.height,
    this.durationSeconds,
    this.fileSizeBytes,
    this.sortOrder = 0,
    required this.createdAt,
  });

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
      id:              json['id'] as String,
      postId:          json['post_id'] as String,
      mediaType:       MediaType.fromString(json['media_type'] as String),
      url:             json['url'] as String,
      thumbnailUrl:    json['thumbnail_url'] as String?,
      width:           json['width'] as int?,
      height:          json['height'] as int?,
      durationSeconds: json['duration_seconds'] as int?,
      fileSizeBytes:   json['file_size_bytes'] as int?,
      sortOrder:       json['sort_order'] as int? ?? 0,
      createdAt:       DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':               id,
      'post_id':          postId,
      'media_type':       mediaType.toDbString(),
      'url':              url,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (fileSizeBytes != null) 'file_size_bytes': fileSizeBytes,
      'sort_order':       sortOrder,
    };
  }

  bool get isVideo => mediaType == MediaType.video;
  bool get isImage => mediaType == MediaType.image;

  @override
  String toString() => 'PostMedia(id: $id, type: $mediaType, url: $url)';
}
