import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/features/explore/data/services/explore_service.dart';
import 'package:mobi/features/explore/presentation/providers/explore_notifier.dart';
import 'package:mobi/features/explore/presentation/widgets/place_card.dart';
import 'package:mobi/shared/models/place.dart';
import 'package:mobi/shared/models/app_category.dart';

void main() {
  group('Place Model - Phase 5 Extensions', () {
    final now = DateTime.now();

    test('Place Model avec catégorie et compteurs', () {
      final place = Place(
        id: 'place-test-1',
        name: 'Plage de Kribi',
        city: 'Kribi',
        address: 'Boulevard de la Plage',
        latitude: 2.9333,
        longitude: 9.9167,
        createdAt: now,
        updatedAt: now,
        postsCount: 5,
        coverImageUrl: 'https://example.com/cover.jpg',
        category: const AppCategory(
          id: 4,
          slug: 'plages',
          nameFr: 'Plages & Détente',
          icon: 'beach_access',
          colorHex: '#10AC84',
          sortOrder: 3,
        ),
      );

      expect(place.postsCount, 5);
      expect(place.coverImageUrl, 'https://example.com/cover.jpg');
      expect(place.category?.nameFr, 'Plages & Détente');
    });

    test('Place copyWith met à jour correctement les champs', () {
      final place = Place(
        id: 'place-test-2',
        name: 'Initial Name',
        createdAt: now,
        updatedAt: now,
      );

      final updated = place.copyWith(
        name: 'Updated Name',
        city: 'Douala',
        postsCount: 10,
      );

      expect(updated.name, 'Updated Name');
      expect(updated.city, 'Douala');
      expect(updated.postsCount, 10);
      expect(updated.id, place.id);
    });
  });

  group('ExploreState & ExploreNotifier', () {
    test('ExploreState valeurs par défaut', () {
      const state = ExploreState();
      expect(state.places, isEmpty);
      expect(state.isLoading, false);
      expect(state.isMapView, false);
      expect(state.selectedCity, 'Toutes');
      expect(state.searchQuery, '');
      expect(state.selectedPlaceOnMap, isNull);
    });

    test('ExploreState copyWith bascule isMapView et gère la sélection', () {
      const state = ExploreState();
      final updated = state.copyWith(
        isMapView: true,
        selectedCity: 'Yaoundé',
        searchQuery: 'Chutes',
      );

      expect(updated.isMapView, true);
      expect(updated.selectedCity, 'Yaoundé');
      expect(updated.searchQuery, 'Chutes');
    });

    test('ExploreNotifier toggleViewMode alterne la vue', () {
      final notifier = ExploreNotifier();
      expect(notifier.state.isMapView, false);

      notifier.toggleViewMode();
      expect(notifier.state.isMapView, true);

      notifier.toggleViewMode();
      expect(notifier.state.isMapView, false);
    });

    test('ExploreNotifier selectCity met à jour la ville', () {
      final notifier = ExploreNotifier();
      notifier.selectCity('Kribi');
      expect(notifier.state.selectedCity, 'Kribi');
    });

    test('ExploreNotifier selectCategory permet de filtrer et de revenir à Toutes avec null', () {
      final notifier = ExploreNotifier();
      notifier.selectCategory(3);
      expect(notifier.state.selectedCategoryId, 3);

      // Revenir à Toutes (null)
      notifier.selectCategory(null);
      expect(notifier.state.selectedCategoryId, isNull);

      // Désélectionner au second tap
      notifier.selectCategory(4);
      expect(notifier.state.selectedCategoryId, 4);
      notifier.selectCategory(4);
      expect(notifier.state.selectedCategoryId, isNull);
    });

    test('ExploreNotifier selectPlaceOnMap sélectionne et désélectionne', () {
      final notifier = ExploreNotifier();
      final place = Place(
        id: 'p-1',
        name: 'Test',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      notifier.selectPlaceOnMap(place);
      expect(notifier.state.selectedPlaceOnMap?.id, 'p-1');

      notifier.selectPlaceOnMap(null);
      expect(notifier.state.selectedPlaceOnMap, isNull);
    });
  });

  group('ExploreService - Données & Villes phares', () {
    test('ExploreService liste les villes principales du Cameroun', () {
      expect(ExploreService.famousCities, contains('Toutes'));
      expect(ExploreService.famousCities, contains('Douala'));
      expect(ExploreService.famousCities, contains('Yaoundé'));
      expect(ExploreService.famousCities, contains('Kribi'));
    });

    test('ExploreService getPlaces filtre les données de démo', () async {
      final service = ExploreService.instance;
      final kribiPlaces = await service.getPlaces(city: 'Kribi');
      expect(kribiPlaces.isNotEmpty, true);
      for (final p in kribiPlaces) {
        expect(p.city.toLowerCase(), contains('kribi'));
      }
    });

    test('ExploreService getPlaces avec recherche textuelle', () async {
      final service = ExploreService.instance;
      final results = await service.getPlaces(query: 'Lobé');
      expect(results.length, 1);
      expect(results.first.name, contains('Lobé'));
    });
  });

  group('PlaceCard Widget', () {
    testWidgets('PlaceCard affiche le nom du lieu et la ville', (tester) async {
      final place = Place(
        id: 'place-card-test',
        name: 'Hôtel Sawa',
        city: 'Douala',
        address: 'Bonanjo, Douala',
        postsCount: 8,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        category: const AppCategory(
          id: 2,
          slug: 'hotels',
          nameFr: 'Hôtels & Hébergements',
          icon: 'hotel',
          colorHex: '#2E86DE',
          sortOrder: 2,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlaceCard(place: place),
          ),
        ),
      );

      expect(find.text('Hôtel Sawa'), findsWidgets);
      expect(find.text('Douala'), findsOneWidget);
      expect(find.text('Hôtels & Hébergements'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
    });
  });
}
