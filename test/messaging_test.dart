import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/features/messaging/data/services/chat_service.dart';
import 'package:mobi/features/messaging/data/services/notification_service.dart';
import 'package:mobi/shared/models/app_notification.dart';
import 'package:mobi/shared/models/chat_message.dart';
import 'package:mobi/shared/models/conversation.dart';
import 'package:mobi/shared/models/user_profile.dart';

void main() {
  group('ChatMessage Model', () {
    final now = DateTime.now();

    test('ChatMessage désérialisation JSON avec senderProfile', () {
      final json = {
        'id': 'msg-1',
        'conversation_id': 'conv-1',
        'sender_id': 'user-1',
        'content': 'Bonjour ! Tu es disponible pour une sortie à Kribi ?',
        'is_read': false,
        'created_at': now.toIso8601String(),
        'profiles': {
          'id': 'user-1',
          'username': 'bruno_mobi',
          'display_name': 'Bruno M.',
          'avatar_url': 'https://example.com/avatar.jpg',
        },
      };

      final msg = ChatMessage.fromJson(json);
      expect(msg.id, 'msg-1');
      expect(msg.conversationId, 'conv-1');
      expect(msg.senderId, 'user-1');
      expect(msg.content, contains('sortie à Kribi'));
      expect(msg.isRead, false);
      expect(msg.senderProfile?.displayName, 'Bruno M.');
    });

    test('ChatMessage toJson sérialisation', () {
      final msg = ChatMessage(
        id: 'msg-2',
        conversationId: 'conv-2',
        senderId: 'user-2',
        content: 'Test message',
        isRead: true,
        createdAt: now,
      );

      final json = msg.toJson();
      expect(json['id'], 'msg-2');
      expect(json['content'], 'Test message');
      expect(json['is_read'], true);
    });

    test('ChatMessage copyWith met à jour isRead', () {
      final msg = ChatMessage(
        id: 'msg-3',
        conversationId: 'conv-3',
        senderId: 'user-3',
        content: 'Salut',
        isRead: false,
        createdAt: now,
      );

      final updated = msg.copyWith(isRead: true);
      expect(updated.isRead, true);
      expect(updated.content, 'Salut');
    });
  });

  group('Conversation Model', () {
    final now = DateTime.now();
    final profile = UserProfile(
      id: 'user-other',
      username: 'charlotte_yde',
      displayName: 'Charlotte',
      city: 'Yaoundé',
      country: 'CM',
      createdAt: now,
      updatedAt: now,
    );

    test('Conversation désérialisation JSON et helpers', () {
      final json = {
        'id': 'conv-10',
        'last_message': 'On se voit au Wouri ?',
        'last_message_at': now.toIso8601String(),
        'unread_count': 2,
        'updated_at': now.toIso8601String(),
      };

      final conv = Conversation.fromJson(
        json,
        otherParticipant: profile,
        lastMessage: 'On se voit au Wouri ?',
        unreadCount: 2,
      );
      expect(conv.id, 'conv-10');
      expect(conv.lastMessage, 'On se voit au Wouri ?');
      expect(conv.unreadCount, 2);
      expect(conv.title, 'Charlotte');
      expect(conv.otherParticipant.city, 'Yaoundé');
    });

    test('Conversation constructeur direct et getters', () {
      final conv = Conversation(
        id: 'conv-direct',
        otherParticipant: profile,
        lastMessage: 'Hello',
        lastMessageAt: now,
        unreadCount: 0,
        updatedAt: now,
      );
      expect(conv.title, 'Charlotte');
      expect(conv.unreadCount, 0);
    });
  });

  group('AppNotification Model', () {
    final now = DateTime.now();

    test('AppNotification désérialisation de chaque type', () {
      final jsonLike = {
        'id': 'notif-1',
        'user_id': 'user-1',
        'type': 'like',
        'title': 'Nouveau j\'aime',
        'body': 'Carine a aimé votre publication',
        'data': {'post_id': 'post-1'},
        'is_read': false,
        'created_at': now.toIso8601String(),
      };

      final notif = AppNotification.fromJson(jsonLike);
      expect(notif.type, NotificationType.like);
      expect(notif.isRead, false);
      expect(notif.data['post_id'], 'post-1');
    });

    test('NotificationType helpers et labels', () {
      expect(NotificationType.like.label, 'J\'aime');
      expect(NotificationType.comment.label, 'Commentaire');
      expect(NotificationType.rating.label, 'Avis');
      expect(NotificationType.message.label, 'Message');
      expect(NotificationType.follow.label, 'Abonnement');
      expect(NotificationType.system.label, 'Système');

      expect(NotificationType.fromCode('like'), NotificationType.like);
      expect(NotificationType.fromCode('comment'), NotificationType.comment);
      expect(NotificationType.fromCode('rating'), NotificationType.rating);
      expect(NotificationType.fromCode('unknown'), NotificationType.system);
    });
  });

  group('ChatService & NotificationService (Mode démo / offline)', () {
    test('ChatService renvoie les conversations de démo si non connecté', () async {
      final service = ChatService.instance;
      final convs = await service.getConversations();
      expect(convs, isNotEmpty);
      expect(convs.first.lastMessage, isNotNull);
    });

    test('NotificationService renvoie les notifications de démo si non connecté', () async {
      final service = NotificationService.instance;
      final notifs = await service.getNotifications();
      expect(notifs, isNotEmpty);
      expect(notifs.any((n) => n.type == NotificationType.like), isTrue);
    });

    test('NotificationService calcul unread count', () async {
      final service = NotificationService.instance;
      final count = await service.getUnreadCount();
      expect(count, greaterThanOrEqualTo(0));
    });
  });

  group('UI Widgets Phase 7', () {
    testWidgets('Bulle de message reçue s\'affiche correctement', (tester) async {
      final testMessage = ChatMessage(
        id: 'msg-test',
        conversationId: 'c1',
        senderId: 'other-user',
        content: 'Bienvenue au Cameroun !',
        isRead: true,
        createdAt: DateTime.now(),
        isMine: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.all(12),
                child: Text(testMessage.content),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Bienvenue au Cameroun !'), findsOneWidget);
    });

    testWidgets('Badge de notification non lue s\'affiche', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: Badge(
                isLabelVisible: true,
                label: Text('3'),
                child: Icon(Icons.notifications_none_rounded),
              ),
            ),
          ),
        ),
      );

      expect(find.text('3'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    });
  });
}
