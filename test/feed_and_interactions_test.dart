import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/shared/models/comment.dart';
import 'package:mobi/shared/models/post.dart';

void main() {
  group('Comment Model', () {
    final now = DateTime.now();
    final json = {
      'id': 'comment-uuid-1',
      'post_id': 'post-uuid-10',
      'user_id': 'user-uuid-20',
      'content': 'Endroit exceptionnel ! À visiter absolument à Douala.',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'profiles': {
        'id': 'user-uuid-20',
        'username': 'patrice_cm',
        'display_name': 'Patrice Manga',
        'avatar_url': 'https://example.com/avatar.jpg',
        'city': 'Douala',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
    };

    test('désérialisation JSON avec profil auteur lié', () {
      final comment = Comment.fromJson(json);
      expect(comment.id, 'comment-uuid-1');
      expect(comment.postId, 'post-uuid-10');
      expect(comment.content, 'Endroit exceptionnel ! À visiter absolument à Douala.');
      expect(comment.author?.displayName, 'Patrice Manga');
      expect(comment.author?.username, 'patrice_cm');
    });

    test('sérialisation toJson', () {
      final comment = Comment.fromJson(json);
      final out = comment.toJson();
      expect(out['post_id'], 'post-uuid-10');
      expect(out['content'], 'Endroit exceptionnel ! À visiter absolument à Douala.');
      expect(out['user_id'], 'user-uuid-20');
    });
  });

  group('Post Model Interactions', () {
    final now = DateTime.now();
    final post = Post(
      id: 'post-test-1',
      userId: 'user-1',
      placeName: 'Kribi Beach',
      title: 'Détente au bord de l\'eau',
      likesCount: 10,
      commentsCount: 3,
      isLiked: false,
      isFavorited: false,
      createdAt: now,
      updatedAt: now,
    );

    test('copyWith inverse correctement l\'état isLiked et met à jour le compteur', () {
      final likedPost = post.copyWith(
        isLiked: true,
        likesCount: post.likesCount + 1,
      );
      expect(likedPost.isLiked, isTrue);
      expect(likedPost.likesCount, 11);

      final unlikedPost = likedPost.copyWith(
        isLiked: false,
        likesCount: likedPost.likesCount - 1,
      );
      expect(unlikedPost.isLiked, isFalse);
      expect(unlikedPost.likesCount, 10);
    });

    test('copyWith met à jour isFavorited indépendamment', () {
      final favPost = post.copyWith(isFavorited: true);
      expect(favPost.isFavorited, isTrue);
      expect(favPost.isLiked, isFalse);
      expect(favPost.likesCount, 10);
    });

    test('copyWith met à jour commentsCount', () {
      final commented = post.copyWith(commentsCount: post.commentsCount + 1);
      expect(commented.commentsCount, 4);
    });
  });
}
