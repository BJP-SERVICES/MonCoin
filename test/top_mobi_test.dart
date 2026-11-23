import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/features/top_mobi/data/services/top_mobi_service.dart';
import 'package:mobi/features/top_mobi/presentation/providers/top_mobi_notifier.dart';
import 'package:mobi/features/top_mobi/presentation/widgets/podium_widget.dart';
import 'package:mobi/features/top_mobi/presentation/widgets/post_podium_widget.dart';
import 'package:mobi/features/top_mobi/presentation/widgets/top_place_tile.dart';
import 'package:mobi/features/top_mobi/presentation/widgets/top_post_tile.dart';
import 'package:mobi/shared/models/place.dart';
import 'package:mobi/shared/models/place_rating.dart';
import 'package:mobi/shared/models/post.dart';

void main() {
  group('PlaceRating Model', () {
    final now = DateTime.now();

    test('PlaceRating désérialisation JSON correcte', () {
      final json = {
        'id': 'rating-uuid-1',
        'user_id': 'user-uuid-1',
        'place_id': 'place-uuid-1',
        'rating': 5,
        'review_text': 'Superbe plage avec coucher de soleil magnifique !',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'profiles': {
          'id': 'user-uuid-1',
          'username': 'paul_biya',
          'display_name': 'Paul B.',
        },
      };

      final rating = PlaceRating.fromJson(json);
      expect(rating.id, 'rating-uuid-1');
      expect(rating.rating, 5);
      expect(rating.reviewText, contains('Superbe plage'));
      expect(rating.authorProfile?.username, 'paul_biya');
    });

    test('PlaceRating sérialisation toJson', () {
      final rating = PlaceRating(
        id: 'rating-2',
        userId: 'user-2',
        placeId: 'place-2',
        rating: 4,
        reviewText: 'Très bon service.',
        createdAt: now,
        updatedAt: now,
      );

      final out = rating.toJson();
      expect(out['id'], 'rating-2');
      expect(out['rating'], 4);
      expect(out['review_text'], 'Très bon service.');
    });

    test('PlaceRating copyWith met à jour les champs', () {
      final rating = PlaceRating(
        id: 'rating-3',
        userId: 'user-3',
        placeId: 'place-3',
        rating: 3,
        createdAt: now,
        updatedAt: now,
      );

      final updated = rating.copyWith(rating: 5, reviewText: 'Corrigé : parfait !');
      expect(updated.rating, 5);
      expect(updated.reviewText, 'Corrigé : parfait !');
      expect(updated.id, 'rating-3');
    });
  });

  group('TopMobiState & TopMobiNotifier', () {
    test('TopMobiState valeurs par défaut', () {
      const state = TopMobiState();
      expect(state.topPlaces, isEmpty);
      expect(state.isLoading, false);
      expect(state.selectedCity, 'Toutes');
      expect(state.selectedCategoryId, isNull);
    });

    test('TopMobiState copyWith', () {
      const state = TopMobiState();
      final updated = state.copyWith(
        selectedCity: 'Douala',
        selectedCategoryId: 1,
      );

      expect(updated.selectedCity, 'Douala');
      expect(updated.selectedCategoryId, 1);
    });

    test('TopMobiNotifier selectCity et selectCategory', () {
      final notifier = TopMobiNotifier();
      notifier.selectCity('Kribi');
      expect(notifier.state.selectedCity, 'Kribi');

      notifier.selectCategory(4);
      expect(notifier.state.selectedCategoryId, 4);

      // Désélectionner la même catégorie
      notifier.selectCategory(4);
      expect(notifier.state.selectedCategoryId, isNull);

      // Sélectionner à nouveau puis réinitialiser avec null (clic sur Toutes)
      notifier.selectCategory(2);
      expect(notifier.state.selectedCategoryId, 2);
      notifier.selectCategory(null);
      expect(notifier.state.selectedCategoryId, isNull);

      // Basculer d'onglet
      notifier.setTab(TopMobiTab.posts);
      expect(notifier.state.activeTab, TopMobiTab.posts);
    });
  });

  group('TopMobiService', () {
    test('getTopPlaces retourne des lieux triés par note décroissante', () async {
      final service = TopMobiService.instance;
      final places = await service.getTopPlaces();
      expect(places.isNotEmpty, true);

      // Vérifier que le tri par note est respecté
      for (int i = 0; i < places.length - 1; i++) {
        expect(places[i].averageRating >= places[i + 1].averageRating, true);
      }
    });

    test('getTopPlaces avec filtre de ville', () async {
      final service = TopMobiService.instance;
      final kribiPlaces = await service.getTopPlaces(city: 'Kribi');
      expect(kribiPlaces.isNotEmpty, true);
      for (final p in kribiPlaces) {
        expect(p.city.toLowerCase(), contains('kribi'));
      }
    });

    test('getTopPosts retourne des publications triées par likes décroissants', () async {
      final service = TopMobiService.instance;
      final topPosts = await service.getTopPosts();
      expect(topPosts.isNotEmpty, true);
      for (int i = 0; i < topPosts.length - 1; i++) {
        expect(topPosts[i].likesCount >= topPosts[i + 1].likesCount, true);
      }
    });

    test('getTopPosts avec filtre de ville camerounaise', () async {
      final service = TopMobiService.instance;
      final yaoundePosts = await service.getTopPosts(city: 'Yaoundé');
      expect(yaoundePosts.isNotEmpty, true);
      for (final p in yaoundePosts) {
        expect(p.city.toLowerCase(), contains('yaoundé'));
      }
    });
  });

  group('TopMobi Widgets', () {
    final now = DateTime.now();
    final samplePlaces = [
      Place(id: 'p-1', name: 'Plage Kribi', city: 'Kribi', averageRating: 4.9, reviewsCount: 30, createdAt: now, updatedAt: now),
      Place(id: 'p-2', name: 'Mont Fébé', city: 'Yaoundé', averageRating: 4.8, reviewsCount: 20, createdAt: now, updatedAt: now),
      Place(id: 'p-3', name: 'Hôtel Sawa', city: 'Douala', averageRating: 4.7, reviewsCount: 15, createdAt: now, updatedAt: now),
    ];

    testWidgets('PodiumWidget affiche les 3 champions avec les bons rangs', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PodiumWidget(topThree: samplePlaces),
          ),
        ),
      );

      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('#3'), findsOneWidget);
      expect(find.text('Plage Kribi'), findsOneWidget);
      expect(find.text('Mont Fébé'), findsOneWidget);
      expect(find.text('Hôtel Sawa'), findsOneWidget);
    });

    testWidgets('TopPlaceTile affiche le rang et les détails du lieu', (tester) async {
      final place = Place(
        id: 'p-4',
        name: 'Chutes de la Métché',
        city: 'Bafoussam',
        averageRating: 4.5,
        reviewsCount: 12,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TopPlaceTile(place: place, rank: 4),
          ),
        ),
      );

      expect(find.text('#4'), findsOneWidget);
      expect(find.text('Chutes de la Métché'), findsOneWidget);
      expect(find.text('Bafoussam'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      expect(find.text('(12 avis)'), findsOneWidget);
    });

    testWidgets('TopPostTile affiche les likes réels et le titre', (tester) async {
      final post = Post(
        id: 'top-test-1',
        userId: 'u-1',
        placeName: 'Chutes de la Lobé',
        title: 'Coucher de soleil sur l\'océan',
        city: 'Kribi',
        likesCount: 248,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TopPostTile(post: post, rank: 1),
          ),
        ),
      );

      expect(find.text('#1'), findsOneWidget);
      expect(find.text('Coucher de soleil sur l\'océan'), findsOneWidget);
      expect(find.text('248'), findsOneWidget);
      expect(find.text('Chutes de la Lobé • Kribi'), findsOneWidget);
    });

    testWidgets('PostPodiumWidget affiche les 3 publications champions avec leurs médailles', (tester) async {
      final posts = [
        Post(id: 'tp-1', userId: 'u-1', placeName: 'Lieu 1', title: 'Top 1', city: 'Douala', likesCount: 300, createdAt: now, updatedAt: now),
        Post(id: 'tp-2', userId: 'u-2', placeName: 'Lieu 2', title: 'Top 2', city: 'Yaoundé', likesCount: 200, createdAt: now, updatedAt: now),
        Post(id: 'tp-3', userId: 'u-3', placeName: 'Lieu 3', title: 'Top 3', city: 'Kribi', likesCount: 100, createdAt: now, updatedAt: now),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PostPodiumWidget(topThree: posts),
          ),
        ),
      );

      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('#3'), findsOneWidget);
      expect(find.text('Top 1'), findsOneWidget);
      expect(find.text('Top 2'), findsOneWidget);
      expect(find.text('Top 3'), findsOneWidget);
    });
  });
}
