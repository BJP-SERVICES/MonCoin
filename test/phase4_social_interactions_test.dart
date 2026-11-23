import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/features/home/presentation/providers/comments_notifier.dart';
import 'package:mobi/features/profile/data/services/follow_service.dart';
import 'package:mobi/features/profile/presentation/providers/follow_provider.dart';
import 'package:mobi/features/messaging/data/services/chat_service.dart';
import 'package:mobi/shared/models/chat_message.dart';
import 'package:mobi/shared/models/comment.dart';

void main() {
  group('Phase 4 - Modèle Comment & Système Pouces Haut / Bas', () {
    test('Comment initialise correctement les compteurs de votes et userVote', () {
      final comment = Comment(
        id: 'c-1',
        postId: 'p-1',
        userId: 'u-1',
        content: 'Super endroit à Yaoundé !',
        createdAt: DateTime(2026, 11, 23, 10, 0),
        updatedAt: DateTime(2026, 11, 23, 10, 0),
        upvotesCount: 5,
        downvotesCount: 1,
        userVote: 1,
      );

      expect(comment.upvotesCount, 5);
      expect(comment.downvotesCount, 1);
      expect(comment.userVote, 1);
      expect(comment.isUpvoted, isTrue);
      expect(comment.isDownvoted, isFalse);
    });

    test('Comment isDownvoted retourne vrai quand userVote == -1', () {
      final comment = Comment(
        id: 'c-2',
        postId: 'p-1',
        userId: 'u-2',
        content: 'Pas terrible',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        upvotesCount: 0,
        downvotesCount: 3,
        userVote: -1,
      );

      expect(comment.isUpvoted, isFalse);
      expect(comment.isDownvoted, isTrue);
    });

    test('Comment copyWith met à jour les votes et userVote', () {
      final original = Comment(
        id: 'c-3',
        postId: 'p-1',
        userId: 'u-1',
        content: 'Original',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final updated = original.copyWith(
        upvotesCount: 10,
        downvotesCount: 2,
        userVote: 1,
      );

      expect(updated.upvotesCount, 10);
      expect(updated.downvotesCount, 2);
      expect(updated.userVote, 1);
      expect(updated.isUpvoted, isTrue);
      expect(original.upvotesCount, 0); // Immutabilité
    });

    test('Comment JSON sérialisation et désérialisation complètes', () {
      final json = {
        'id': 'c-4',
        'post_id': 'p-2',
        'user_id': 'u-3',
        'content': 'Test JSON',
        'created_at': '2026-11-23T12:00:00.000Z',
        'updated_at': '2026-11-23T12:00:00.000Z',
        'upvotes_count': 12,
        'downvotes_count': 4,
        'user_vote': -1,
      };

      final comment = Comment.fromJson(json);
      expect(comment.id, 'c-4');
      expect(comment.upvotesCount, 12);
      expect(comment.downvotesCount, 4);
      expect(comment.userVote, -1);
      expect(comment.isDownvoted, isTrue);

      final backToJson = comment.toJson();
      expect(backToJson['upvotes_count'], 12);
      expect(backToJson['downvotes_count'], 4);
      expect(backToJson['user_vote'], -1);
    });
  });

  group('Phase 4 - Système de vote optimiste dans CommentsNotifier', () {
    test('voteComment bascule pouce haut puis annulation', () async {
      final notifier = CommentsNotifier('post-test');
      final c1 = Comment(
        id: 'c-test-1',
        postId: 'post-test',
        userId: 'u-1',
        content: 'Test vote',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        upvotesCount: 0,
        downvotesCount: 0,
        userVote: 0,
      );

      notifier.state = CommentsState(comments: [c1]);

      // 1. Clic Pouce Haut (+1)
      await notifier.voteComment(commentId: 'c-test-1', targetVote: 1);
      expect(notifier.state.comments.first.userVote, 1);
      expect(notifier.state.comments.first.upvotesCount, 1);
      expect(notifier.state.comments.first.downvotesCount, 0);

      // 2. Deuxième clic Pouce Haut -> Annulation (0)
      await notifier.voteComment(commentId: 'c-test-1', targetVote: 1);
      expect(notifier.state.comments.first.userVote, 0);
      expect(notifier.state.comments.first.upvotesCount, 0);
      expect(notifier.state.comments.first.downvotesCount, 0);
    });

    test('voteComment bascule de pouce haut vers pouce bas directement', () async {
      final notifier = CommentsNotifier('post-test-2');
      final c1 = Comment(
        id: 'c-test-2',
        postId: 'post-test-2',
        userId: 'u-1',
        content: 'Test switch vote',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        upvotesCount: 1,
        downvotesCount: 0,
        userVote: 1,
      );

      notifier.state = CommentsState(comments: [c1]);

      // Clic Pouce Bas -> Annule upvote et applique downvote
      await notifier.voteComment(commentId: 'c-test-2', targetVote: -1);
      expect(notifier.state.comments.first.userVote, -1);
      expect(notifier.state.comments.first.upvotesCount, 0);
      expect(notifier.state.comments.first.downvotesCount, 1);
    });
  });

  group('Phase 4 - Abonnements & Désabonnements (FollowService & FollowNotifier)', () {
    test('FollowService bascule l\'état d\'abonnement localement', () async {
      final service = FollowService.instance;
      const targetUser = 'user-test-follow-1';

      // 1. Initialement non suivi
      final initial = await service.isFollowing(targetUser);
      expect(initial, isFalse);

      // 2. Bascule -> Abonné
      final followed = await service.toggleFollow(targetUser);
      expect(followed, isTrue);
      expect(await service.isFollowing(targetUser), isTrue);

      // 3. Bascule -> Désabonné
      final unfollowed = await service.toggleFollow(targetUser);
      expect(unfollowed, isFalse);
      expect(await service.isFollowing(targetUser), isFalse);
    });

    test('FollowNotifier gère le statut et toggleFollow', () async {
      final notifier = FollowNotifier('user-test-follow-2');
      // Attendre initialisation asynchrone
      await Future.delayed(const Duration(milliseconds: 50));

      final firstToggle = await notifier.toggleFollow();
      expect(firstToggle, isTrue);
      expect(notifier.state.isFollowing, isTrue);

      final secondToggle = await notifier.toggleFollow();
      expect(secondToggle, isFalse);
      expect(notifier.state.isFollowing, isFalse);
    });
  });

  group('Phase 4 - Messagerie 1-à-1 & Temps Réel', () {
    test('ChatService streamMessages émet les messages', () async {
      final stream = ChatService.instance.streamMessages('conv-demo-1');
      final messages = await stream.first;

      expect(messages, isNotEmpty);
      expect(messages.first.conversationId, 'conv-demo-1');
      expect(messages.first.content, isNotEmpty);
    });

    test('ChatMessage copyWith met à jour isRead', () {
      final msg = ChatMessage(
        id: 'msg-test',
        conversationId: 'conv-1',
        senderId: 'user-1',
        content: 'Hello !',
        isRead: false,
        createdAt: DateTime.now(),
        isMine: true,
      );

      final readMsg = msg.copyWith(isRead: true);
      expect(readMsg.isRead, isTrue);
      expect(msg.isRead, isFalse);
    });

    test('Conversation désérialisation et informations participants', () {
      final conv = sampleConversations.first;
      expect(conv.id, 'conv-demo-1');
      expect(conv.otherParticipant.displayName, 'Samuel E.');
      expect(conv.lastMessage, isNotNull);
      expect(conv.unreadCount, 1);
    });
  });
}
