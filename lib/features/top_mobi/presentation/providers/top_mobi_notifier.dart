import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/models/place_rating.dart';
import '../../data/services/top_mobi_service.dart';

class TopMobiState {
  final List<Place> topPlaces;
  final bool isLoading;
  final int? selectedCategoryId;
  final String selectedCity;
  final String? error;

  const TopMobiState({
    this.topPlaces = const [],
    this.isLoading = false,
    this.selectedCategoryId,
    this.selectedCity = 'Toutes',
    this.error,
  });

  TopMobiState copyWith({
    List<Place>? topPlaces,
    bool? isLoading,
    int? selectedCategoryId,
    bool clearCategory = false,
    String? selectedCity,
    String? error,
  }) {
    return TopMobiState(
      topPlaces:          topPlaces ?? this.topPlaces,
      isLoading:          isLoading ?? this.isLoading,
      selectedCategoryId: clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      selectedCity:        selectedCity ?? this.selectedCity,
      error:               error,
    );
  }
}

class TopMobiNotifier extends StateNotifier<TopMobiState> {
  TopMobiNotifier() : super(const TopMobiState()) {
    loadTopPlaces();
  }

  final TopMobiService _service = TopMobiService.instance;

  Future<void> loadTopPlaces() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final results = await _service.getTopPlaces(
        categoryId: state.selectedCategoryId,
        city: state.selectedCity == 'Toutes' ? null : state.selectedCity,
      );
      state = state.copyWith(
        topPlaces: results,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger le classement TOP MOBI.',
      );
    }
  }

  void selectCategory(int? categoryId) {
    if (state.selectedCategoryId == categoryId) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategoryId: categoryId);
    }
    loadTopPlaces();
  }

  void selectCity(String city) {
    if (state.selectedCity == city) return;
    state = state.copyWith(selectedCity: city);
    loadTopPlaces();
  }

  Future<void> refresh() => loadTopPlaces();
}

final topMobiProvider = StateNotifierProvider<TopMobiNotifier, TopMobiState>((ref) {
  return TopMobiNotifier();
});

final placeRatingsProvider =
    FutureProvider.family<List<PlaceRating>, String>((ref, placeId) async {
  return TopMobiService.instance.getPlaceRatings(placeId);
});

final userRatingProvider =
    FutureProvider.family<PlaceRating?, String>((ref, placeId) async {
  return TopMobiService.instance.getUserRatingForPlace(placeId);
});
