import 'user_profile.dart';

/// Modèle Comment — représente un commentaire d'un membre sur une publication
/// avec système de vote (pouce haut / upvote et pouce bas / downvote).
class Comment {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final UserProfile? author;
  final int upvotesCount;
  final int downvotesCount;
  /// Vote de l'utilisateur connecté : 1 = pouce haut, -1 = pouce bas, 0 ou null = aucun
  final int userVote;

  const Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.author,
    this.upvotesCount = 0,
    this.downvotesCount = 0,
    this.userVote = 0,
  });

  bool get isUpvoted => userVote == 1;
  bool get isDownvoted => userVote == -1;

  Comment copyWith({
    String? id,
    String? postId,
    String? userId,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    UserProfile? author,
    int? upvotesCount,
    int? downvotesCount,
    int? userVote,
  }) {
    return Comment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      author: author ?? this.author,
      upvotesCount: upvotesCount ?? this.upvotesCount,
      downvotesCount: downvotesCount ?? this.downvotesCount,
      userVote: userVote ?? this.userVote,
    );
  }

  factory Comment.fromJson(Map<String, dynamic> json, {String? currentUserId}) {
    // Calcul ou lecture du userVote si présent
    int vote = 0;
    if (json['user_vote'] != null) {
      vote = json['user_vote'] as int? ?? 0;
    } else if (json['comment_votes'] != null && json['comment_votes'] is List) {
      final votesList = json['comment_votes'] as List<dynamic>;
      if (currentUserId != null) {
        final myVote = votesList.firstWhere(
          (v) => v['user_id'] == currentUserId,
          orElse: () => null,
        );
        if (myVote != null) {
          vote = myVote['vote'] as int? ?? 0;
        }
      }
    }

    return Comment(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      author: json['profiles'] != null
          ? UserProfile.fromJson(Map<String, dynamic>.from(json['profiles'] as Map))
          : null,
      upvotesCount: json['upvotes_count'] as int? ?? 0,
      downvotesCount: json['downvotes_count'] as int? ?? 0,
      userVote: vote,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'user_id': userId,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'upvotes_count': upvotesCount,
      'downvotes_count': downvotesCount,
      'user_vote': userVote,
    };
  }

  @override
  String toString() =>
      'Comment(id: $id, author: ${author?.displayName}, content: $content, upvotes: $upvotesCount, downvotes: $downvotesCount)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Comment && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
