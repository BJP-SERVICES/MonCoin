import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/connectivity_service.dart';
import '../services/local_cache_service.dart';
import '../../features/home/data/services/feed_service.dart';
import '../../features/explore/data/services/explore_service.dart';

/// Service de synchronisation du cache local.
/// Se déclenche au démarrage et à chaque reconnexion.
class CacheSyncService {
  CacheSyncService._();
  static final CacheSyncService instance = CacheSyncService._();

  bool _isSyncing = false;

  /// Synchronise le cache local depuis Supabase si on est en ligne.
  /// Silencieux en cas d'erreur.
  Future<void> syncIfOnline() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final isOnline = await ConnectivityService.instance.isOnline();
      if (!isOnline) return;

      await Future.wait([
        _syncPosts(),
        _syncPlaces(),
      ]);
    } catch (_) {
      // Synchro silencieuse — ne pas bloquer l'UI
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncPosts() async {
    try {
      final posts = await FeedService.instance.getFeedPosts(limit: 30, offset: 0);
      if (posts.isNotEmpty) {
        await LocalCacheService.instance.cachePosts(posts);
      }
    } catch (_) {}
  }

  Future<void> _syncPlaces() async {
    try {
      final places = await ExploreService.instance.getPlaces(limit: 30, offset: 0);
      if (places.isNotEmpty) {
        await LocalCacheService.instance.cachePlaces(places);
      }
    } catch (_) {}
  }
}

// ── Provider Riverpod ────────────────────────────────────────────────
final cacheSyncServiceProvider = Provider<CacheSyncService>((ref) {
  // Écoute les changements de connectivité pour re-synchroniser à la reconnexion
  ref.listen(connectivityStreamProvider, (previous, next) {
    final wasOffline = previous?.value == false;
    final isNowOnline = next.value == true;
    if (wasOffline && isNowOnline) {
      // Reconnexion : synchroniser en arrière-plan
      CacheSyncService.instance.syncIfOnline();
    }
  });
  return CacheSyncService.instance;
});
