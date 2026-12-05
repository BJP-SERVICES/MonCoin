import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/chat_message.dart';
import '../../../../shared/models/conversation.dart';
import '../../../../shared/models/user_profile.dart';

/// Données de démonstration pour le mode déconnecté / visiteur
final List<Conversation> sampleConversations = [
  Conversation(
    id: 'conv-demo-1',
    otherParticipant: UserProfile(
      id: 'user-demo-1',
      username: 'samuel_etoo',
      displayName: 'Samuel E.',
      city: 'Douala',
      country: 'CM',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&q=80',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      updatedAt: DateTime.now(),
    ),
    lastMessage: 'Je te conseille vivement la plage de Grand Batanga !',
    lastMessageAt: DateTime.now().subtract(const Duration(minutes: 25)),
    unreadCount: 1,
    updatedAt: DateTime.now().subtract(const Duration(minutes: 25)),
  ),
  Conversation(
    id: 'conv-demo-2',
    otherParticipant: UserProfile(
      id: 'user-demo-2',
      username: 'carine_mobi',
      displayName: 'Carine Ngo',
      city: 'Yaoundé',
      country: 'CM',
      avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&q=80',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      updatedAt: DateTime.now(),
    ),
    lastMessage: 'Le restaurant à Bonapriso était super.',
    lastMessageAt: DateTime.now().subtract(const Duration(hours: 3)),
    unreadCount: 0,
    updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
  ),
];

final List<ChatMessage> sampleMessages = [
  ChatMessage(
    id: 'msg-demo-1',
    conversationId: 'conv-demo-1',
    senderId: 'user-demo-1',
    content: 'Bonjour ! Tu cherches un bon endroit à visiter à Kribi ?',
    isRead: true,
    createdAt: DateTime.now().subtract(const Duration(minutes: 40)),
    isMine: false,
  ),
  ChatMessage(
    id: 'msg-demo-2',
    conversationId: 'conv-demo-1',
    senderId: 'current-user-id',
    content: 'Oui tout à fait, surtout des plages calmes et propres.',
    isRead: true,
    createdAt: DateTime.now().subtract(const Duration(minutes: 32)),
    isMine: true,
  ),
  ChatMessage(
    id: 'msg-demo-3',
    conversationId: 'conv-demo-1',
    senderId: 'user-demo-1',
    content: 'Je te conseille vivement la plage de Grand Batanga !',
    isRead: false,
    createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
    isMine: false,
  ),
];

/// Service gérant la messagerie privée entre membres
class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  SupabaseClient? get _clientSafe {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  /// Récupère la liste des conversations de l'utilisateur connecté
  Future<List<Conversation>> getConversations() async {
    final client = _clientSafe;
    if (client == null) return sampleConversations;

    final user = client.auth.currentUser;
    if (user == null) return sampleConversations;

    try {
      // 1. Récupérer les ID des conversations de l'utilisateur
      final partsRes = await client
          .from('conversation_participants')
          .select('conversation_id, last_read_at')
          .eq('user_id', user.id)
          .timeout(const Duration(seconds: 5));

      final partsList = partsRes as List<dynamic>;
      if (partsList.isEmpty) return [];

      final convIds = partsList.map((p) => p['conversation_id'] as String).toList();

      // 2. Pour chaque conversation, récupérer l'autre participant et le dernier message
      final conversations = <Conversation>[];

      for (final convId in convIds) {
        try {
          // Trouver l'autre participant (sans jointure profiles(*) directe qui échoue sous PostgREST)
          final otherPartRes = await _client
              .from('conversation_participants')
              .select('user_id')
              .eq('conversation_id', convId)
              .neq('user_id', user.id)
              .maybeSingle()
              .timeout(const Duration(seconds: 4));

          if (otherPartRes == null || otherPartRes['user_id'] == null) continue;
          final otherUserId = otherPartRes['user_id'] as String;

          final otherProfileRes = await _client
              .from('profiles')
              .select()
              .eq('id', otherUserId)
              .maybeSingle()
              .timeout(const Duration(seconds: 4));

          if (otherProfileRes == null) continue;

          final otherProfile = UserProfile.fromJson(
            Map<String, dynamic>.from(otherProfileRes as Map),
          );

          // Récupérer le dernier message
          final lastMsgRes = await _client
              .from('messages')
              .select()
              .eq('conversation_id', convId)
              .order('created_at', ascending: false)
              .limit(1)
              .maybeSingle()
              .timeout(const Duration(seconds: 4));

          // Compter les messages non lus
          final unreadRes = await _client
              .from('messages')
              .select('id')
              .eq('conversation_id', convId)
              .eq('is_read', false)
              .neq('sender_id', user.id)
              .timeout(const Duration(seconds: 4));

          final unreadCount = (unreadRes as List<dynamic>).length;

          conversations.add(
            Conversation(
              id: convId,
              otherParticipant: otherProfile,
              lastMessage: lastMsgRes?['content'] as String?,
              lastMessageAt: lastMsgRes != null
                  ? DateTime.parse(lastMsgRes['created_at'] as String)
                  : DateTime.now(),
              unreadCount: unreadCount,
              updatedAt: lastMsgRes != null
                  ? DateTime.parse(lastMsgRes['created_at'] as String)
                  : DateTime.now(),
            ),
          );
        } catch (_) {}
      }

      // Trier par message le plus récent
      conversations.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      return conversations;
    } catch (_) {
      return [];
    }
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Récupère ou crée une conversation avec un autre utilisateur
  Future<String> getOrCreateConversation(String otherUserId) async {
    if (!AppConfig.isConfigured) return 'conv-demo-1';

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté.');

    if (user.id == otherUserId) {
      throw Exception('Impossible de créer une conversation avec soi-même.');
    }

    if (!_uuidRegex.hasMatch(otherUserId)) {
      throw Exception('Cet auteur est un compte de démonstration.');
    }

    try {
      // 1. Tenter via le RPC atomique (sans récursion RLS)
      try {
        final rpcRes = await _client
            .rpc('get_or_create_conversation', params: {'p_other_user_id': otherUserId})
            .timeout(const Duration(seconds: 5));
        if (rpcRes is String && rpcRes.isNotEmpty) {
          return rpcRes;
        }
      } on PostgrestException catch (rpcErr) {
        // Si la fonction RPC n'est pas encore déployée, continuer avec le fallback
        final msg = rpcErr.message.toLowerCase();
        if (!msg.contains('could not find the function') &&
            rpcErr.code != 'PGRST202' &&
            rpcErr.code != '42883') {
          rethrow;
        }
      }

      // 2. Fallback : chercher si une conversation commune existe déjà
      final myConvs = await _client
          .from('conversation_participants')
          .select('conversation_id')
          .eq('user_id', user.id);

      final myConvIds = (myConvs as List<dynamic>)
          .map((c) => c['conversation_id'] as String)
          .toList();

      if (myConvIds.isNotEmpty) {
        final existing = await _client
            .from('conversation_participants')
            .select('conversation_id')
            .inFilter('conversation_id', myConvIds)
            .eq('user_id', otherUserId)
            .maybeSingle();

        if (existing != null) {
          return existing['conversation_id'] as String;
        }
      }

      // 3. Créer une nouvelle conversation avec UUID généré côté client
      final convId = const Uuid().v4();
      await _client.from('conversations').insert({'id': convId});

      // 4. Ajouter les 2 participants
      await _client.from('conversation_participants').insert([
        {'conversation_id': convId, 'user_id': user.id},
        {'conversation_id': convId, 'user_id': otherUserId},
      ]);

      return convId;
    } on PostgrestException catch (e) {
      if (e.code == '42P17' || e.message.contains('infinite recursion')) {
        throw Exception(
          'Messagerie en cours de mise à jour (RLS). Exécutez la migration 013_fix_messaging_rls_and_rpc.sql sur Supabase.',
        );
      }
      throw Exception('Erreur serveur messagerie : ${e.message}');
    } catch (e) {
      throw Exception('Impossible de démarrer la conversation : $e');
    }
  }

  /// Récupère les messages d'une conversation
  Future<List<ChatMessage>> getMessages(String conversationId, {int limit = 50}) async {
    if (!AppConfig.isConfigured) return sampleMessages;

    final user = _client.auth.currentUser;
    final currentUserId = user?.id;

    try {
      final response = await _client
          .from('messages')
          .select('*')
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true)
          .limit(limit)
          .timeout(const Duration(seconds: 6));

      final list = (response as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      // Enrichir avec les profils expéditeurs sans jointure PostgREST
      final senderIds = list
          .map((m) => m['sender_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final profilesMap = <String, Map<String, dynamic>>{};
      if (senderIds.isNotEmpty) {
        try {
          final profRes = await _client
              .from('profiles')
              .select('*')
              .inFilter('id', senderIds)
              .timeout(const Duration(seconds: 3));
          for (final p in profRes as List<dynamic>) {
            final map = Map<String, dynamic>.from(p as Map);
            profilesMap[map['id'] as String] = map;
          }
        } catch (_) {}
      }

      return list.map((json) {
        final sid = json['sender_id'] as String?;
        if (sid != null && profilesMap.containsKey(sid)) {
          json['profiles'] = profilesMap[sid];
        }
        return ChatMessage.fromJson(
          json,
          currentUserId: currentUserId,
        );
      }).toList();
    } catch (_) {
      return currentUserId != null ? [] : sampleMessages;
    }
  }

  /// Envoie un nouveau message
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    if (!AppConfig.isConfigured) {
      return ChatMessage(
        id: 'msg-local-${DateTime.now().millisecondsSinceEpoch}',
        conversationId: conversationId,
        senderId: 'current-user-id',
        content: content,
        isRead: false,
        createdAt: DateTime.now(),
        isMine: true,
      );
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté.');

    final response = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': user.id,
          'content': content.trim(),
        })
        .select('*')
        .single();

    return ChatMessage.fromJson(
      Map<String, dynamic>.from(response as Map),
      currentUserId: user.id,
    );
  }

  /// Stream en temps réel des messages d'une conversation (Supabase Realtime)
  Stream<List<ChatMessage>> streamMessages(String conversationId) {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) {
      return Stream.value(sampleMessages);
    }

    final user = client.auth.currentUser;
    final currentUserId = user?.id;

    try {
      return client
          .from('messages')
          .stream(primaryKey: ['id'])
          .eq('conversation_id', conversationId)
          .order('created_at', ascending: true)
          .map((rows) {
            return rows.map((json) {
              return ChatMessage.fromJson(
                Map<String, dynamic>.from(json),
                currentUserId: currentUserId,
              );
            }).toList();
          });
    } catch (_) {
      return Stream.value(sampleMessages);
    }
  }

  /// Marque une conversation comme lue
  Future<void> markConversationAsRead(String conversationId) async {
    if (!AppConfig.isConfigured) return;

    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      await _client
          .from('messages')
          .update({'is_read': true})
          .eq('conversation_id', conversationId)
          .neq('sender_id', user.id);

      await _client
          .from('conversation_participants')
          .update({'last_read_at': DateTime.now().toIso8601String()})
          .eq('conversation_id', conversationId)
          .eq('user_id', user.id);
    } catch (_) {}
  }
}
