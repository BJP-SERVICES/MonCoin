import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/post.dart';
import '../../../../core/services/local_cache_service.dart';
import '../../../../core/providers/app_providers.dart';
import '../../data/services/feed_service.dart';
import '../../data/services/interaction_service.dart';
import '../../../publish/data/services/publish_service.dart';

/// État du fil d'actualité MOBI.
class FeedState {
  final List<Post> posts;
  final bool isLoading;
  final bool isRefreshing;
  final bool hasMore;
  final String? error;
  final String? selectedCity;

  const FeedState({
    this.posts = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.hasMore = true,
    this.error,
    this.selectedCity,
  });

  FeedState copyWith({
    List<Post>? posts,
    bool? isLoading,
    bool? isRefreshing,
    bool? hasMore,
    String? error,
    String? selectedCity,
    bool clearCity = false,
  }) {
    return FeedState(
      posts:        posts ?? this.posts,
      isLoading:    isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      hasMore:      hasMore ?? this.hasMore,
      error:        error,
      selectedCity: clearCity ? null : (selectedCity ?? this.selectedCity),
    );
  }
}

class FeedNotifier extends StateNotifier<FeedState> {
  FeedNotifier(this._ref) : super(const FeedState()) {
    loadInitial();
  }

  final Ref _ref;
  final FeedService _feedService = FeedService.instance;
  final InteractionService _interactionService = InteractionService.instance;
  final LocalCacheService _cache = LocalCacheService.instance;
  static const int _pageSize = 10;

  /// Verrou pour empêcher les likes concurrents sur le même post
  final Set<String> _likeLock = {};
  /// Verrou pour empêcher les favoris concurrents sur le même post
  final Set<String> _favoriteLock = {};

  bool get _isOnline => _ref.read(isOnlineProvider);

  // ── Chargement initial ──────────────────────────────────────
  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Si hors connexion : charger depuis le cache local
      if (!_isOnline) {
        final cached = await _cache.getCachedPosts();
        state = state.copyWith(
          posts: cached,
          isLoading: false,
          hasMore: false,
        );
        return;
      }

      final posts = await _feedService.getFeedPosts(
        limit: _pageSize,
        offset: 0,
        cityFilter: state.selectedCity,
      );

      // Mettre à jour le cache si connexion réussie
      if (posts.isNotEmpty) {
        await _cache.cachePosts(posts);
      }

      state = state.copyWith(
        posts: posts,
        isLoading: false,
        hasMore: posts.length >= _pageSize,
      );
    } catch (e) {
      // Fallback sur le cache en cas d'erreur réseau
      final cached = await _cache.getCachedPosts();
      state = state.copyWith(
        posts: cached,
        isLoading: false,
        hasMore: false,
        error: cached.isEmpty
            ? 'Impossible de charger le fil. Vérifiez votre connexion.'
            : null,
      );
    }
  }

  // ── Rafraîchissement Pull-to-refresh ─────────────────────────
  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true, error: null);
    try {
      final posts = await _feedService.getFeedPosts(
        limit: _pageSize,
        offset: 0,
        cityFilter: state.selectedCity,
      );
      state = state.copyWith(
        posts: posts,
        isRefreshing: false,
        hasMore: posts.length >= _pageSize,
      );
    } catch (_) {
      state = state.copyWith(isRefreshing: false);
    }
  }

  // ── Pagination infinie ──────────────────────────────────────
  Future<void> loadMore() async {
    if (state.isLoading || state.isRefreshing || !state.hasMore) return;

    try {
      final nextPosts = await _feedService.getFeedPosts(
        limit: _pageSize,
        offset: state.posts.length,
        cityFilter: state.selectedCity,
      );
      state = state.copyWith(
        posts: [...state.posts, ...nextPosts],
        hasMore: nextPosts.length >= _pageSize,
      );
    } catch (_) {
      // Échec silencieux de pagination
    }
  }

  // ── Filtre par ville ────────────────────────────────────────
  void filterByCity(String? city) {
    if (city == null || city.trim().isEmpty || city.toLowerCase() == 'toutes') {
      state = state.copyWith(clearCity: true);
    } else {
      state = state.copyWith(selectedCity: city.trim());
    }
    loadInitial();
  }

  // ── Mettre à jour les informations d'un auteur dans le fil ──
  void updateAuthorInfo({
    required String userId,
    required String displayName,
    required String username,
    String? avatarUrl,
  }) {
    bool hasChanged = false;
    final updatedList = state.posts.map((post) {
      if (post.userId == userId && post.author != null) {
        hasChanged = true;
        final updatedAuthor = post.author!.copyWith(
          displayName: displayName,
          username:    username,
          avatarUrl:   avatarUrl ?? post.author!.avatarUrl,
        );
        return post.copyWith(author: updatedAuthor);
      }
      return post;
    }).toList();

    if (hasChanged) {
      state = state.copyWith(posts: updatedList);
    }
  }

  // ── Toggle Like (Optimiste + Verrou anti-rebond) ─────────────
  Future<void> toggleLike(String postId) async {
    // Empêcher les appels concurrents sur le même post
    if (_likeLock.contains(postId)) return;
    _likeLock.add(postId);

    final index = state.posts.indexWhere((p) => p.id == postId);
    if (index == -1) {
      _likeLock.remove(postId);
      return;
    }

    final original = state.posts[index];
    final wasLiked = original.isLiked;

    // Mise à jour optimiste immédiate dans l'UI
    final optimisticPost = original.copyWith(
      isLiked: !wasLiked,
      likesCount: wasLiked ? original.likesCount - 1 : original.likesCount + 1,
    );

    final updatedPosts = List<Post>.from(state.posts);
    updatedPosts[index] = optimisticPost;
    state = state.copyWith(posts: updatedPosts);

    try {
      final serverLiked = await _interactionService.toggleLike(postId);
      if (serverLiked != !wasLiked) {
        // En cas de divergence avec le serveur, réaligner
        final reconciled = original.copyWith(
          isLiked: serverLiked,
          likesCount: serverLiked ? original.likesCount + 1 : original.likesCount,
        );
        final list = List<Post>.from(state.posts);
        list[index] = reconciled;
        state = state.copyWith(posts: list);
      }
    } catch (_) {
      // Rollback en cas d'erreur
      final rollbackList = List<Post>.from(state.posts);
      rollbackList[index] = original;
      state = state.copyWith(posts: rollbackList);
      rethrow;
    } finally {
      _likeLock.remove(postId);
    }
  }

  // ── Double Tap Like (TikTok / Instagram style) ──────────────
  /// Like la publication lors d'un double tap si elle n'est pas déjà likée
  Future<void> doubleTapLike(String postId) async {
    final index = state.posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;
    final post = state.posts[index];
    if (!post.isLiked) {
      await toggleLike(postId);
    }
  }

  // ── Toggle Favori (Optimiste + Verrou anti-rebond) ───────────
  Future<void> toggleFavorite(String postId) async {
    // Empêcher les appels concurrents sur le même post
    if (_favoriteLock.contains(postId)) return;
    _favoriteLock.add(postId);

    final index = state.posts.indexWhere((p) => p.id == postId);
    if (index == -1) {
      _favoriteLock.remove(postId);
      return;
    }

    final original = state.posts[index];
    final wasFavorited = original.isFavorited;

    // Mise à jour optimiste
    final optimisticPost = original.copyWith(isFavorited: !wasFavorited);
    final updatedPosts = List<Post>.from(state.posts);
    updatedPosts[index] = optimisticPost;
    state = state.copyWith(posts: updatedPosts);

    try {
      await _interactionService.toggleFavorite(postId);
    } catch (_) {
      // Rollback
      final rollbackList = List<Post>.from(state.posts);
      rollbackList[index] = original;
      state = state.copyWith(posts: rollbackList);
      rethrow;
    } finally {
      _favoriteLock.remove(postId);
    }
  }

  // Incrémenter le compteur de commentaires localement lors d'un nouvel envoi
  void incrementCommentsCount(String postId) {
    final index = state.posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;
    final current = state.posts[index];
    final updated = List<Post>.from(state.posts);
    updated[index] = current.copyWith(commentsCount: current.commentsCount + 1);
    state = state.copyWith(posts: updated);
  }

  // ── Suppression réactive d'une publication dans le fil ─────────
  void removePost(String postId) {
    final updated = state.posts.where((p) => p.id != postId).toList();
    state = state.copyWith(posts: updated);
    _cache.cachePosts(updated);
  }

  // ── Supprimer la publication (optimiste + backend) ────────────
  Future<void> deletePost(String postId, {String? postAuthorId}) async {
    final original = List<Post>.from(state.posts);
    removePost(postId);

    try {
      await PublishService.instance.deletePost(postId, postAuthorId: postAuthorId);
    } catch (e) {
      // Rollback en cas d'échec
      state = state.copyWith(posts: original);
      _cache.cachePosts(original);
      rethrow;
    }
  }
}

final feedProvider = StateNotifierProvider<FeedNotifier, FeedState>((ref) {
  return FeedNotifier(ref);
});
