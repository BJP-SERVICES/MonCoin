import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/models/place_rating.dart';
import '../../../../shared/models/post.dart';
import '../../data/services/top_mobi_service.dart';

enum TopMobiTab {
  places, // Classement des établissements par notes & avis
  posts,  // Classement des publications par likes réels & vues
}

class TopMobiState {
  final List<Place> topPlaces;
  final List<Post> topPosts;
  final bool isLoading;
  final int? selectedCategoryId;
  final String selectedCity;
  final TopMobiTab activeTab;
  final String? error;

  const TopMobiState({
    this.topPlaces = const [],
    this.topPosts = const [],
    this.isLoading = false,
    this.selectedCategoryId,
    this.selectedCity = 'Toutes',
    this.activeTab = TopMobiTab.places,
    this.error,
  });

  TopMobiState copyWith({
    List<Place>? topPlaces,
    List<Post>? topPosts,
    bool? isLoading,
    int? selectedCategoryId,
    bool clearCategory = false,
    String? selectedCity,
    TopMobiTab? activeTab,
    String? error,
  }) {
    return TopMobiState(
      topPlaces:          topPlaces ?? this.topPlaces,
      topPosts:           topPosts ?? this.topPosts,
      isLoading:          isLoading ?? this.isLoading,
      selectedCategoryId: clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      selectedCity:        selectedCity ?? this.selectedCity,
      activeTab:           activeTab ?? this.activeTab,
      error:               error,
    );
  }
}

class TopMobiNotifier extends StateNotifier<TopMobiState> {
  TopMobiNotifier() : super(const TopMobiState()) {
    loadTopData();
  }

  final TopMobiService _service = TopMobiService.instance;

  Future<void> loadTopData() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final cityFilter = state.selectedCity == 'Toutes' ? null : state.selectedCity;
      
      final results = await Future.wait([
        _service.getTopPlaces(
          categoryId: state.selectedCategoryId,
          city: cityFilter,
        ),
        _service.getTopPosts(
          categoryId: state.selectedCategoryId,
          city: cityFilter,
        ),
      ]);

      state = state.copyWith(
        topPlaces: results[0] as List<Place>,
        topPosts: results[1] as List<Post>,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger le classement TOP MOBI.',
      );
    }
  }

  void setTab(TopMobiTab tab) {
    if (state.activeTab == tab) return;
    state = state.copyWith(activeTab: tab);
  }

  void selectCategory(int? categoryId) {
    if (categoryId == null || state.selectedCategoryId == categoryId) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategoryId: categoryId);
    }
    loadTopData();
  }

  void selectCity(String city) {
    if (state.selectedCity == city) return;
    state = state.copyWith(selectedCity: city);
    loadTopData();
  }

  Future<void> refresh() => loadTopData();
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
