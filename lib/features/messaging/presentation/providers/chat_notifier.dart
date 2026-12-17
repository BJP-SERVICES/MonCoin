import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/chat_message.dart';
import '../../../../shared/models/conversation.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/services/chat_service.dart';

// ============================================================
// État de la liste des conversations
// ============================================================

class ConversationsState {
  final List<Conversation> conversations;
  final bool isLoading;
  final String? error;

  const ConversationsState({
    this.conversations = const [],
    this.isLoading = false,
    this.error,
  });

  ConversationsState copyWith({
    List<Conversation>? conversations,
    bool? isLoading,
    String? error,
  }) {
    return ConversationsState(
      conversations: conversations ?? this.conversations,
      isLoading:     isLoading ?? this.isLoading,
      error:         error,
    );
  }
}

class ConversationsNotifier extends StateNotifier<ConversationsState> {
  ConversationsNotifier() : super(const ConversationsState()) {
    loadConversations();
    _subscribeRealtime();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      loadConversations(silent: true);
    });
  }

  final ChatService _service = ChatService.instance;
  RealtimeChannel? _channel;
  Timer? _pollTimer;

  void _subscribeRealtime() {
    if (!AppConfig.isConfigured) return;
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;

      _channel = client
          .channel('public:messages:conv_${user.id}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'messages',
            callback: (_) {
              loadConversations(silent: true);
            },
          )
          .subscribe();
    } catch (_) {}
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> loadConversations({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, error: null);
    }
    try {
      final list = await _service.getConversations();
      if (mounted) {
        state = state.copyWith(conversations: list, isLoading: false);
      }
    } catch (e) {
      if (!silent && mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'Impossible de charger vos conversations.',
        );
      }
    }
  }

  Future<void> refresh() => loadConversations();
}

final conversationsProvider =
    StateNotifierProvider<ConversationsNotifier, ConversationsState>((ref) {
  ref.watch(authStatusProvider);
  return ConversationsNotifier();
});

final unreadMessagesCountProvider = Provider<int>((ref) {
  final convs = ref.watch(conversationsProvider).conversations;
  return convs.fold<int>(0, (sum, c) => sum + c.unreadCount);
});


// ============================================================
// État d'une discussion active (Chat actif)
// ============================================================

class ActiveChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final bool isSending;
  final String? error;

  const ActiveChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.error,
  });

  ActiveChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    bool? isSending,
    String? error,
  }) {
    return ActiveChatState(
      messages:  messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      error:     error,
    );
  }
}

class ActiveChatNotifier extends StateNotifier<ActiveChatState> {
  final String conversationId;
  final ChatService _service = ChatService.instance;
  StreamSubscription<List<ChatMessage>>? _subscription;

  ActiveChatNotifier(this.conversationId) : super(const ActiveChatState()) {
    loadMessages();
    _subscribeToRealtime();
  }

  void _subscribeToRealtime() {
    _subscription = _service.streamMessages(conversationId).listen((newMessages) {
      if (newMessages.isNotEmpty) {
        state = state.copyWith(messages: newMessages, isLoading: false);
        _service.markConversationAsRead(conversationId);
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> loadMessages() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getMessages(conversationId);
      state = state.copyWith(messages: list, isLoading: false);
      _service.markConversationAsRead(conversationId);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les messages.',
      );
    }
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    state = state.copyWith(isSending: true);
    try {
      final sent = await _service.sendMessage(
        conversationId: conversationId,
        content: text,
      );
      // Si le stream n'a pas encore émis, insertion optimiste
      if (!state.messages.any((m) => m.id == sent.id)) {
        state = state.copyWith(
          messages: [...state.messages, sent],
          isSending: false,
        );
      } else {
        state = state.copyWith(isSending: false);
      }
    } catch (e) {
      state = state.copyWith(
        isSending: false,
        error: "Erreur lors de l'envoi du message.",
      );
    }
  }

  void addIncomingMessage(ChatMessage message) {
    state = state.copyWith(messages: [...state.messages, message]);
    _service.markConversationAsRead(conversationId);
  }
}

final activeChatProvider =
    StateNotifierProvider.family<ActiveChatNotifier, ActiveChatState, String>(
  (ref, conversationId) => ActiveChatNotifier(conversationId),
);
