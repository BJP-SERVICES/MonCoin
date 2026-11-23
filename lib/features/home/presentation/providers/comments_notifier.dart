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
      if (list.isNotEmpty || state.comments.isEmpty) {
        state = state.copyWith(comments: list, isLoading: false);
      } else {
        state = state.copyWith(isLoading: false);
      }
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

  /// Vote pouce haut (targetVote = 1) ou pouce bas (targetVote = -1) avec mise à jour optimiste
  Future<void> voteComment({
    required String commentId,
    required int targetVote,
  }) async {
    final idx = state.comments.indexWhere((c) => c.id == commentId);
    if (idx == -1) return;

    final original = state.comments[idx];
    final currentVote = original.userVote;
    final int newVote = (currentVote == targetVote) ? 0 : targetVote;

    int newUpvotes = original.upvotesCount;
    int newDownvotes = original.downvotesCount;
    if (currentVote == 1) newUpvotes = (newUpvotes - 1).clamp(0, 999999);
    if (currentVote == -1) newDownvotes = (newDownvotes - 1).clamp(0, 999999);
    if (newVote == 1) newUpvotes += 1;
    if (newVote == -1) newDownvotes += 1;

    // Mise à jour optimiste immédiate
    final optimisticComment = original.copyWith(
      userVote: newVote,
      upvotesCount: newUpvotes,
      downvotesCount: newDownvotes,
    );

    final updatedList = List<Comment>.from(state.comments);
    updatedList[idx] = optimisticComment;
    state = state.copyWith(comments: updatedList);

    try {
      final res = await _interactionService.voteComment(
        commentId: commentId,
        targetVote: targetVote,
        currentVote: currentVote,
        currentUpvotes: original.upvotesCount,
        currentDownvotes: original.downvotesCount,
      );

      final currentIdx = state.comments.indexWhere((c) => c.id == commentId);
      if (currentIdx != -1) {
        final reconciled = original.copyWith(
          userVote: res.userVote,
          upvotesCount: res.upvotes,
          downvotesCount: res.downvotes,
        );
        final list = List<Comment>.from(state.comments);
        list[currentIdx] = reconciled;
        state = state.copyWith(comments: list);
      }
    } catch (_) {
      // Rollback en cas d'erreur
      final rollbackIdx = state.comments.indexWhere((c) => c.id == commentId);
      if (rollbackIdx != -1) {
        final rollback = List<Comment>.from(state.comments);
        rollback[rollbackIdx] = original;
        state = state.copyWith(comments: rollback);
      }
    }
  }
}

final commentsProvider = StateNotifierProvider.autoDispose
    .family<CommentsNotifier, CommentsState, String>((ref, postId) {
  return CommentsNotifier(postId);
});
