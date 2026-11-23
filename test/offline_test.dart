import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobi/core/services/local_cache_service.dart';
import 'package:mobi/core/services/connectivity_service.dart';
import 'package:mobi/core/providers/app_providers.dart';
import 'package:mobi/core/widgets/offline_banner_widget.dart';
import 'package:mobi/shared/models/post.dart';
import 'package:mobi/shared/models/place.dart';
import 'package:mobi/shared/models/app_category.dart';

// ── Helpers ──────────────────────────────────────────────────────────────
Post _makePost(String id) => Post(
      id: id,
      userId: 'user-1',
      placeName: 'Test Place',
      title: 'Test Post $id',
      city: 'Douala',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

Place _makePlace(String id) => Place(
      id: id,
      name: 'Lieu $id',
      city: 'Yaoundé',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

// ── Groupe 1 : LocalCacheService ─────────────────────────────────────────
void main() {
  group('LocalCacheService — cache publications', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      LocalCacheService.instance.resetPrefsForTest();
    });

    test('cachePosts puis getCachedPosts retourne les mêmes posts', () async {
      final cache = LocalCacheService.instance;
      final posts = [_makePost('p1'), _makePost('p2'), _makePost('p3')];

      await cache.cachePosts(posts);
      final cached = await cache.getCachedPosts();

      expect(cached.length, 3);
      expect(cached.map((p) => p.id).toList(), ['p1', 'p2', 'p3']);
    });

    test('getCachedPosts retourne [] si cache vide', () async {
      final cache = LocalCacheService.instance;
      final cached = await cache.getCachedPosts();
      expect(cached, isEmpty);
    });

    test('clearAll efface les publications', () async {
      final cache = LocalCacheService.instance;
      await cache.cachePosts([_makePost('p1')]);
      await cache.clearAll();
      final cached = await cache.getCachedPosts();
      expect(cached, isEmpty);
    });
  });

  // ── Groupe 2 : LocalCacheService — Lieux ─────────────────────────────
  group('LocalCacheService — cache lieux', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      LocalCacheService.instance.resetPrefsForTest();
    });

    test('cachePlaces puis getCachedPlaces retourne les mêmes lieux', () async {
      final cache = LocalCacheService.instance;
      final places = [_makePlace('l1'), _makePlace('l2')];

      await cache.cachePlaces(places);
      final cached = await cache.getCachedPlaces();

      expect(cached.length, 2);
      expect(cached.map((p) => p.id).toList(), ['l1', 'l2']);
    });

    test('clearAll efface aussi les lieux', () async {
      final cache = LocalCacheService.instance;
      await cache.cachePlaces([_makePlace('l1')]);
      await cache.clearAll();
      final cached = await cache.getCachedPlaces();
      expect(cached, isEmpty);
    });
  });

  // ── Groupe 3 : LocalCacheService — Timestamp ──────────────────────────
  group('LocalCacheService — validité du cache', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      LocalCacheService.instance.resetPrefsForTest();
    });

    test('isCacheValid retourne false si cache vide', () async {
      final cache = LocalCacheService.instance;
      final valid = await cache.isCacheValid();
      expect(valid, isFalse);
    });

    test('isCacheValid retourne true après un cachePosts', () async {
      final cache = LocalCacheService.instance;
      await cache.cachePosts([_makePost('p1')]);
      final valid = await cache.isCacheValid();
      expect(valid, isTrue);
    });

    test('cacheTimestamp est null si cache vide', () async {
      final cache = LocalCacheService.instance;
      final ts = await cache.cacheTimestamp;
      expect(ts, isNull);
    });

    test('cacheTimestamp est défini après un cache', () async {
      final cache = LocalCacheService.instance;
      final before = DateTime.now();
      await cache.cachePlaces([_makePlace('l1')]);
      final ts = await cache.cacheTimestamp;
      expect(ts, isNotNull);
      expect(ts!.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
    });
  });

  // ── Groupe 4 : Sérialisation Post.toJson() ────────────────────────────
  group('Post.toJson() / fromJson() — round-trip cache', () {
    test('Post avec author, media et category se sérialise correctement', () {
      final category = const AppCategory(
        id: 1,
        slug: 'restaurants',
        nameFr: 'Restaurant',
        icon: 'restaurant',
        colorHex: '#FF6B35',
        sortOrder: 1,
      );
      final post = Post(
        id: 'post-rt',
        userId: 'user-rt',
        placeName: 'Lobe Falls',
        title: 'Magnifique chute',
        city: 'Kribi',
        categoryId: 1,
        category: category,
        isLiked: true,
        isFavorited: false,
        likesCount: 42,
        createdAt: DateTime(2026, 6, 1, 12),
        updatedAt: DateTime(2026, 6, 1, 12),
      );

      final json = post.toJson();
      final restored = Post.fromJson(json);

      expect(restored.id, 'post-rt');
      expect(restored.title, 'Magnifique chute');
      expect(restored.isLiked, isTrue);
      expect(restored.likesCount, 42);
      expect(restored.category?.nameFr, 'Restaurant');
    });

    test('Post minimal se sérialise sans erreur', () {
      final post = _makePost('min');
      final json = post.toJson();
      final restored = Post.fromJson(json);
      expect(restored.id, 'min');
    });
  });

  // ── Groupe 5 : Sérialisation Place.toJson() ───────────────────────────
  group('Place.toJson() / fromJson() — round-trip cache', () {
    test('Place avec catégorie se sérialise correctement', () {
      final place = Place(
        id: 'place-rt',
        name: 'Mont Fébé',
        city: 'Yaoundé',
        address: 'Sommet',
        latitude: 3.9167,
        longitude: 11.5167,
        averageRating: 4.5,
        reviewsCount: 10,
        postsCount: 5,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final json = place.toJson();
      final restored = Place.fromJson(json);

      expect(restored.id, 'place-rt');
      expect(restored.name, 'Mont Fébé');
      expect(restored.averageRating, 4.5);
      expect(restored.postsCount, 5);
    });
  });

  // ── Groupe 6 : isOnlineProvider ──────────────────────────────────────
  group('isOnlineProvider', () {
    test('valeur par défaut est true', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(isOnlineProvider), isTrue);
    });

    test('peut être mis à false', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(isOnlineProvider.notifier).state = false;
      expect(container.read(isOnlineProvider), isFalse);
    });
  });

  // ── Groupe 7 : ConnectivityService ───────────────────────────────────
  group('ConnectivityService', () {
    test('instance singleton', () {
      expect(
        ConnectivityService.instance,
        same(ConnectivityService.instance),
      );
    });

    test('isOnline retourne un bool', () async {
      // En environnement de test, connectivity_plus retourne none → false
      final result = await ConnectivityService.instance.isOnline();
      expect(result, isA<bool>());
    });
  });

  // ── Groupe 8 : OfflineBannerWidget ───────────────────────────────────
  group('OfflineBannerWidget', () {
    testWidgets('se rend sans erreur quand en ligne', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Stack(
                children: const [
                  SizedBox(height: 200),
                  OfflineBannerWidget(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      // La bannière ne s'affiche pas quand online : pas de texte hors-ligne
      expect(find.text('Mode hors connexion — données locales'), findsNothing);
    });

    testWidgets('affiche la bannière quand isOnlineProvider est false', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.reset);

      // Surcharger le provider de stream pour simuler hors-ligne
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityStreamProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Stack(
                children: const [
                  SizedBox(height: 200),
                  OfflineBannerWidget(),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Mode hors connexion — données locales'),
        findsOneWidget,
      );
    });
  });
}
