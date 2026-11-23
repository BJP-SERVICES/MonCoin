import 'user_profile.dart';

/// Type de notification MOBI
enum NotificationType {
  like,
  comment,
  message,
  follow,
  rating,
  system;

  static NotificationType fromCode(String code) {
    return NotificationType.values.firstWhere(
      (e) => e.name == code,
      orElse: () => NotificationType.system,
    );
  }

  String get label {
    switch (this) {
      case NotificationType.like:
        return 'J\'aime';
      case NotificationType.comment:
        return 'Commentaire';
      case NotificationType.message:
        return 'Message';
      case NotificationType.follow:
        return 'Abonnement';
      case NotificationType.rating:
        return 'Avis';
      case NotificationType.system:
        return 'Système';
    }
  }
}

/// Modèle AppNotification — notification in-app reçue par un utilisateur
class AppNotification {
  final String id;
  final String userId;
  final String? senderId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime createdAt;
  final UserProfile? senderProfile;

  const AppNotification({
    required this.id,
    required this.userId,
    this.senderId,
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
    this.senderProfile,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String? ?? 'system';
    final nType = NotificationType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => NotificationType.system,
    );

    return AppNotification(
      id:            json['id'] as String,
      userId:        json['user_id'] as String,
      senderId:      json['sender_id'] as String?,
      type:          nType,
      title:         json['title'] as String,
      body:          json['body'] as String,
      data:          json['data'] != null ? Map<String, dynamic>.from(json['data'] as Map) : const {},
      isRead:        json['is_read'] as bool? ?? false,
      createdAt:     DateTime.parse(json['created_at'] as String),
      senderProfile: json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':         id,
      'user_id':    userId,
      if (senderId != null) 'sender_id': senderId,
      'type':       type.name,
      'title':      title,
      'body':       body,
      'data':       data,
      'is_read':    isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AppNotification copyWith({
    String? id,
    String? userId,
    String? senderId,
    NotificationType? type,
    String? title,
    String? body,
    Map<String, dynamic>? data,
    bool? isRead,
    DateTime? createdAt,
    UserProfile? senderProfile,
  }) {
    return AppNotification(
      id:            id ?? this.id,
      userId:        userId ?? this.userId,
      senderId:      senderId ?? this.senderId,
      type:          type ?? this.type,
      title:         title ?? this.title,
      body:          body ?? this.body,
      data:          data ?? this.data,
      isRead:        isRead ?? this.isRead,
      createdAt:     createdAt ?? this.createdAt,
      senderProfile: senderProfile ?? this.senderProfile,
    );
  }

  @override
  String toString() => 'AppNotification(id: $id, title: $title, isRead: $isRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
