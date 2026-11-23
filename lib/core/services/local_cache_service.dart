import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/models/post.dart';
import '../../shared/models/place.dart';

/// Service de cache local basé sur SharedPreferences (JSON sérialisé).
/// Utilisé pour le mode hors connexion MOBI.
class LocalCacheService {
  LocalCacheService._();
  static final LocalCacheService instance = LocalCacheService._();

  static const String _keyPosts   = 'cache_posts_v1';
  static const String _keyPlaces  = 'cache_places_v1';
  static const String _keyProfiles = 'cache_profiles_v1';
  static const String _keyCacheTs = 'cache_timestamp_v1';
  static const Duration _maxAge   = Duration(hours: 24);

  SharedPreferences? _prefs;

  /// Réinitialise le cache interne de SharedPreferences.
  /// À utiliser UNIQUEMENT dans les tests.
  // ignore: invalid_use_of_visible_for_testing_member
  void resetPrefsForTest() {
    _prefs = null;
  }

  Future<SharedPreferences> get _sp async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── Validité du cache ───────────────────────────────────────────────
  Future<bool> isCacheValid() async {
    final sp = await _sp;
    final tsStr = sp.getString(_keyCacheTs);
    if (tsStr == null) return false;
    final ts = DateTime.tryParse(tsStr);
    if (ts == null) return false;
    return DateTime.now().difference(ts) < _maxAge;
  }

  Future<DateTime?> get cacheTimestamp async {
    final sp = await _sp;
    final tsStr = sp.getString(_keyCacheTs);
    if (tsStr == null) return null;
    return DateTime.tryParse(tsStr);
  }

  Future<void> _touchTimestamp() async {
    final sp = await _sp;
    await sp.setString(_keyCacheTs, DateTime.now().toIso8601String());
  }

  // ── Cache Publications ──────────────────────────────────────────────
  Future<void> cachePosts(List<Post> posts) async {
    final sp = await _sp;
    final jsonList = posts.map((p) => p.toJson()).toList();
    await sp.setString(_keyPosts, jsonEncode(jsonList));
    await _touchTimestamp();
  }

  Future<List<Post>> getCachedPosts() async {
    final sp = await _sp;
    final raw = sp.getString(_keyPosts);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Post.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Cache Lieux ────────────────────────────────────────────────────
  Future<void> cachePlaces(List<Place> places) async {
    final sp = await _sp;
    final jsonList = places.map((p) => p.toJson()).toList();
    await sp.setString(_keyPlaces, jsonEncode(jsonList));
    await _touchTimestamp();
  }

  Future<List<Place>> getCachedPlaces() async {
    final sp = await _sp;
    final raw = sp.getString(_keyPlaces);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Place.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Cache Profils (mini) ────────────────────────────────────────────
  Future<void> cacheProfiles(List<Map<String, dynamic>> profiles) async {
    final sp = await _sp;
    await sp.setString(_keyProfiles, jsonEncode(profiles));
    await _touchTimestamp();
  }

  Future<List<Map<String, dynamic>>> getCachedProfiles() async {
    final sp = await _sp;
    final raw = sp.getString(_keyProfiles);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Effacer le cache ───────────────────────────────────────────────
  Future<void> clearAll() async {
    final sp = await _sp;
    await sp.remove(_keyPosts);
    await sp.remove(_keyPlaces);
    await sp.remove(_keyProfiles);
    await sp.remove(_keyCacheTs);
  }
}
