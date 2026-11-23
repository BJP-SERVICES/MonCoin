import 'user_profile.dart';

/// Modèle ChatMessage — représente un message dans une discussion privée
class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final bool isRead;
  final DateTime createdAt;
  final bool isMine;
  final UserProfile? senderProfile;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.isRead = false,
    required this.createdAt,
    this.isMine = false,
    this.senderProfile,
  });

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) {
    final sender = json['sender_id'] as String;
    return ChatMessage(
      id:             json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId:       sender,
      content:        json['content'] as String,
      isRead:         json['is_read'] as bool? ?? false,
      createdAt:      DateTime.parse(json['created_at'] as String),
      isMine:         currentUserId != null && sender == currentUserId,
      senderProfile:  json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':              id,
      'conversation_id': conversationId,
      'sender_id':       senderId,
      'content':         content,
      'is_read':         isRead,
      'created_at':      createdAt.toIso8601String(),
    };
  }

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? content,
    bool? isRead,
    DateTime? createdAt,
    bool? isMine,
    UserProfile? senderProfile,
  }) {
    return ChatMessage(
      id:             id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId:       senderId ?? this.senderId,
      content:        content ?? this.content,
      isRead:         isRead ?? this.isRead,
      createdAt:      createdAt ?? this.createdAt,
      isMine:         isMine ?? this.isMine,
      senderProfile:  senderProfile ?? this.senderProfile,
    );
  }

  @override
  String toString() => 'ChatMessage(id: $id, content: $content, isMine: $isMine)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessage && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
