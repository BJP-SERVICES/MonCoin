import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/follow_service.dart';

class FollowState {
  final bool isFollowing;
  final bool isLoading;

  const FollowState({
    this.isFollowing = false,
    this.isLoading = false,
  });

  FollowState copyWith({
    bool? isFollowing,
    bool? isLoading,
  }) {
    return FollowState(
      isFollowing: isFollowing ?? this.isFollowing,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class FollowNotifier extends StateNotifier<FollowState> {
  final String targetUserId;
  final FollowService _service = FollowService.instance;

  FollowNotifier(this.targetUserId) : super(const FollowState(isLoading: true)) {
    _init();
  }

  Future<void> _init() async {
    try {
      final following = await _service.isFollowing(targetUserId);
      state = state.copyWith(isFollowing: following, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> toggleFollow() async {
    final prev = state.isFollowing;
    // Optimiste
    state = state.copyWith(isFollowing: !prev);
    try {
      final result = await _service.toggleFollow(targetUserId);
      state = state.copyWith(isFollowing: result);
      return result;
    } catch (e) {
      // Rollback
      state = state.copyWith(isFollowing: prev);
      rethrow;
    }
  }
}

final followNotifierProvider = StateNotifierProvider.autoDispose
    .family<FollowNotifier, FollowState, String>((ref, targetUserId) {
  return FollowNotifier(targetUserId);
});
