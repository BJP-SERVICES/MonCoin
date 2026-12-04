import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/services/explore_service.dart';
import '../providers/explore_notifier.dart';
import '../widgets/place_card.dart';
import '../widgets/explore_map_view.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(exploreProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Barre de recherche ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.paddingPageH,
                AppDimensions.spacingM,
                AppDimensions.paddingPageH,
                AppDimensions.spacingS,
              ),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (val) {
                  ref.read(exploreProvider.notifier).setSearchQuery(val);
                },
                decoration: InputDecoration(
                  hintText: 'Rechercher un lieu, plage, hôtel...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref.read(exploreProvider.notifier).setSearchQuery('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? AppColors.surfaceDark : AppColors.cardBackground,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.border,
                    ),
                  ),
                ),
              ),
            ),

            // ── Sélecteur de villes du Cameroun ─────────────────
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingPageH),
                itemCount: ExploreService.famousCities.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final city = ExploreService.famousCities[index];
                  final isSelected = state.selectedCity == city;

                  return ChoiceChip(
                    label: Text(city),
                    selected: isSelected,
                    onSelected: (_) {
                      ref.read(exploreProvider.notifier).selectCity(city);
                    },
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      fontFamily: 'Poppins',
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.neutral300),
                      ),
                    ),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // ── Sélecteur horizontal de catégories ──────────────
            categoriesAsync.when(
              data: (categories) {
                return SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingPageH),
                    itemCount: categories.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        final isSelected = state.selectedCategoryId == null;
                        return FilterChip(
                          label: const Text('Toutes'),
                          selected: isSelected,
                          onSelected: (_) {
                            ref.read(exploreProvider.notifier).selectCategory(null);
                          },
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            fontFamily: 'Poppins',
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.neutral300),
                            ),
                          ),
                          showCheckmark: false,
                        );
                      }

                      final cat = categories[index - 1];
                      final isSelected = state.selectedCategoryId == cat.id;

                      return FilterChip(
                        label: Text(cat.nameFr),
                        selected: isSelected,
                        onSelected: (_) {
                          ref.read(exploreProvider.notifier).selectCategory(cat.id);
                        },
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimary),
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          fontFamily: 'Poppins',
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: isSelected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.neutral300),
                          ),
                        ),
                        showCheckmark: false,
                      );
                    },
                  ),
                );
              },
              loading: () => const SizedBox(height: 40),
              error: (_, __) => const SizedBox(height: 40),
            ),
            const SizedBox(height: 8),

            // ── Contenu principal : Liste ou Carte ──────────────
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.isMapView
                      ? ExploreMapView(places: state.places)
                      : state.places.isEmpty
                          ? RefreshIndicator(
                              onRefresh: ref.read(exploreProvider.notifier).refresh,
                              child: ListView(
                                children: [
                                  const SizedBox(height: 80),
                                  MobiEmptyState(
                                    icon: Icons.search_off_rounded,
                                    title: 'Aucun lieu trouvé',
                                    subtitle: 'Essayez de modifier votre recherche ou vos filtres.',
                                    actionLabel: 'Réinitialiser',
                                    onAction: () {
                                      _searchCtrl.clear();
                                      ref.read(exploreProvider.notifier).setSearchQuery('');
                                      ref.read(exploreProvider.notifier).selectCity('Toutes');
                                      ref.read(exploreProvider.notifier).selectCategory(null);
                                    },
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: ref.read(exploreProvider.notifier).refresh,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final w = constraints.maxWidth;
                                  if (w < ResponsiveBreakpoints.mobileMax) {
                                    return ListView.builder(
                                      padding: const EdgeInsets.only(bottom: 80),
                                      itemCount: state.places.length,
                                      itemBuilder: (context, index) {
                                        return PlaceCard(place: state.places[index]);
                                      },
                                    );
                                  }
                                  final crossAxisCount = w >= 1050 ? 3 : 2;
                                  return Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 1200),
                                      child: GridView.builder(
                                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: crossAxisCount,
                                          crossAxisSpacing: 16,
                                          mainAxisSpacing: 16,
                                          childAspectRatio: 0.92,
                                        ),
                                        itemCount: state.places.length,
                                        itemBuilder: (context, index) {
                                          return PlaceCard(place: state.places[index]);
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),

      // ── Bouton flottant de bascule Liste / Carte ─────────
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'view_mode_toggle_fab',
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () {
          ref.read(exploreProvider.notifier).toggleViewMode();
        },
        icon: Icon(
          state.isMapView ? Icons.view_list_rounded : Icons.map_rounded,
        ),
        label: Text(
          state.isMapView ? 'Mode Liste' : 'Mode Carte',
          style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
        ),
      ),
    );
  }
}
