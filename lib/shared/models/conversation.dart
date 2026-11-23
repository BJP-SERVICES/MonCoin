import 'user_profile.dart';

/// Modèle Conversation — représente une discussion privée entre deux membres MOBI
class Conversation {
  final String id;
  final UserProfile otherParticipant;
  final String? lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final DateTime updatedAt;

  const Conversation({
    required this.id,
    required this.otherParticipant,
    this.lastMessage,
    required this.lastMessageAt,
    this.unreadCount = 0,
    required this.updatedAt,
  });

  factory Conversation.fromJson(
    Map<String, dynamic> json, {
    required UserProfile otherParticipant,
    String? lastMessage,
    DateTime? lastMessageAt,
    int unreadCount = 0,
  }) {
    return Conversation(
      id:               json['id'] as String,
      otherParticipant: otherParticipant,
      lastMessage:      lastMessage ?? json['last_message'] as String?,
      lastMessageAt:    lastMessageAt ??
          (json['last_message_at'] != null
              ? DateTime.parse(json['last_message_at'] as String)
              : DateTime.parse(json['updated_at'] as String)),
      unreadCount:      unreadCount,
      updatedAt:        DateTime.parse(json['updated_at'] as String),
    );
  }

  String get title => otherParticipant.displayName.isNotEmpty
      ? otherParticipant.displayName
      : 'Membre MOBI';

  Conversation copyWith({
    String? id,
    UserProfile? otherParticipant,
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
    DateTime? updatedAt,
  }) {
    return Conversation(
      id:               id ?? this.id,
      otherParticipant: otherParticipant ?? this.otherParticipant,
      lastMessage:      lastMessage ?? this.lastMessage,
      lastMessageAt:    lastMessageAt ?? this.lastMessageAt,
      unreadCount:      unreadCount ?? this.unreadCount,
      updatedAt:        updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Conversation(id: $id, with: ${otherParticipant.displayName})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Conversation && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
