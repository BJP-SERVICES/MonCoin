import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/chat_message.dart';
import '../../../../shared/models/conversation.dart';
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
  }

  final ChatService _service = ChatService.instance;

  Future<void> loadConversations() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getConversations();
      state = state.copyWith(conversations: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger vos conversations.',
      );
    }
  }

  Future<void> refresh() => loadConversations();
}

final conversationsProvider =
    StateNotifierProvider<ConversationsNotifier, ConversationsState>((ref) {
  return ConversationsNotifier();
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
  ActiveChatNotifier(this.conversationId) : super(const ActiveChatState()) {
    loadMessages();
  }

  final ChatService _service = ChatService.instance;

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
      state = state.copyWith(
        messages: [...state.messages, sent],
        isSending: false,
      );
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
