import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/comment.dart';
import '../../data/services/interaction_service.dart';

class CommentsState {
  final List<Comment> comments;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;

  const CommentsState({
    this.comments = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.error,
  });

  CommentsState copyWith({
    List<Comment>? comments,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
  }) {
    return CommentsState(
      comments:     comments ?? this.comments,
      isLoading:    isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error:        error,
    );
  }
}

class CommentsNotifier extends StateNotifier<CommentsState> {
  final String postId;
  CommentsNotifier(this.postId) : super(const CommentsState()) {
    loadComments();
  }

  final InteractionService _interactionService = InteractionService.instance;

  Future<void> loadComments() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _interactionService.getComments(postId);
      state = state.copyWith(comments: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les commentaires.',
      );
    }
  }

  Future<Comment?> addComment(String content) async {
    state = state.copyWith(isSubmitting: true, error: null);
    try {
      final comment = await _interactionService.addComment(
        postId: postId,
        content: content,
      );
      state = state.copyWith(
        comments: [...state.comments, comment],
        isSubmitting: false,
      );
      return comment;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  Future<void> deleteComment(String commentId) async {
    try {
      await _interactionService.deleteComment(commentId);
      final updated = state.comments.where((c) => c.id != commentId).toList();
      state = state.copyWith(comments: updated);
    } catch (_) {}
  }
}

final commentsProvider = StateNotifierProvider.autoDispose
    .family<CommentsNotifier, CommentsState, String>((ref, postId) {
  return CommentsNotifier(postId);
});
