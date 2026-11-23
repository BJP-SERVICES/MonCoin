import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/place.dart';
import '../../data/services/explore_service.dart';

/// État de l'écran Explorer
class ExploreState {
  final List<Place> places;
  final bool isLoading;
  final bool isMapView;
  final int? selectedCategoryId;
  final String selectedCity;
  final String searchQuery;
  final String? error;
  final Place? selectedPlaceOnMap;

  const ExploreState({
    this.places = const [],
    this.isLoading = false,
    this.isMapView = false,
    this.selectedCategoryId,
    this.selectedCity = 'Toutes',
    this.searchQuery = '',
    this.error,
    this.selectedPlaceOnMap,
  });

  ExploreState copyWith({
    List<Place>? places,
    bool? isLoading,
    bool? isMapView,
    int? selectedCategoryId,
    bool clearCategory = false,
    String? selectedCity,
    String? searchQuery,
    String? error,
    Place? selectedPlaceOnMap,
    bool clearSelectedPlace = false,
  }) {
    return ExploreState(
      places:              places ?? this.places,
      isLoading:           isLoading ?? this.isLoading,
      isMapView:           isMapView ?? this.isMapView,
      selectedCategoryId:  clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      selectedCity:        selectedCity ?? this.selectedCity,
      searchQuery:         searchQuery ?? this.searchQuery,
      error:               error,
      selectedPlaceOnMap:  clearSelectedPlace ? null : (selectedPlaceOnMap ?? this.selectedPlaceOnMap),
    );
  }
}

class ExploreNotifier extends StateNotifier<ExploreState> {
  ExploreNotifier() : super(const ExploreState()) {
    loadPlaces();
  }

  final ExploreService _service = ExploreService.instance;

  Future<void> loadPlaces() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final results = await _service.getPlaces(
        query: state.searchQuery.isEmpty ? null : state.searchQuery,
        categoryId: state.selectedCategoryId,
        city: state.selectedCity == 'Toutes' ? null : state.selectedCity,
      );
      state = state.copyWith(
        places: results,
        isLoading: false,
        clearSelectedPlace: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger les lieux.',
      );
    }
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
    loadPlaces();
  }

  void selectCategory(int? categoryId) {
    if (categoryId == null || state.selectedCategoryId == categoryId) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategoryId: categoryId);
    }
    loadPlaces();
  }

  void selectCity(String city) {
    if (state.selectedCity == city) return;
    state = state.copyWith(selectedCity: city);
    loadPlaces();
  }

  void toggleViewMode() {
    state = state.copyWith(isMapView: !state.isMapView);
  }

  void setMapView(bool isMap) {
    state = state.copyWith(isMapView: isMap);
  }

  void selectPlaceOnMap(Place? place) {
    if (place == null) {
      state = state.copyWith(clearSelectedPlace: true);
    } else {
      state = state.copyWith(selectedPlaceOnMap: place);
    }
  }

  Future<void> refresh() => loadPlaces();
}

final exploreProvider = StateNotifierProvider<ExploreNotifier, ExploreState>((ref) {
  return ExploreNotifier();
});

final placeDetailsProvider =
    FutureProvider.family<PlaceDetails?, String>((ref, placeId) async {
  return ExploreService.instance.getPlaceDetails(placeId);
});
