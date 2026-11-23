import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../explore/data/services/explore_service.dart';
import '../providers/top_mobi_notifier.dart';
import '../widgets/podium_widget.dart';
import '../widgets/top_place_tile.dart';

class TopMobiScreen extends ConsumerWidget {
  const TopMobiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(topMobiProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, color: AppColors.badgeGold, size: 24),
            const SizedBox(width: 8),
            Text(
              'TOP MOBI',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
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
                      ref.read(topMobiProvider.notifier).selectCity(city);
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
                            ref.read(topMobiProvider.notifier).selectCategory(null);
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
                          ref.read(topMobiProvider.notifier).selectCategory(cat.id);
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

            // ── Contenu principal avec Podium et Liste ──────────
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.topPlaces.isEmpty
                      ? RefreshIndicator(
                          onRefresh: ref.read(topMobiProvider.notifier).refresh,
                          child: ListView(
                            children: [
                              const SizedBox(height: 80),
                              MobiEmptyState(
                                icon: Icons.emoji_events_outlined,
                                title: 'Aucun établissement classé',
                                subtitle: 'Soyez le premier à noter des lieux dans cette catégorie ou ville.',
                                actionLabel: 'Voir tous les lieux',
                                onAction: () {
                                  ref.read(topMobiProvider.notifier).selectCity('Toutes');
                                  ref.read(topMobiProvider.notifier).selectCategory(null);
                                },
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: ref.read(topMobiProvider.notifier).refresh,
                          child: CustomScrollView(
                            slivers: [
                              // Podium TOP 3
                              if (state.topPlaces.length >= 3) ...[
                                SliverToBoxAdapter(
                                  child: PodiumWidget(
                                    topThree: state.topPlaces.sublist(0, 3),
                                  ),
                                ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppDimensions.paddingPageH,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          'La suite du classement',
                                          style: theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${state.topPlaces.length - 3} autres lieux',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Liste du rang 4 au dernier
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final rank = index + 4;
                                      final place = state.topPlaces[index + 3];
                                      return TopPlaceTile(place: place, rank: rank);
                                    },
                                    childCount: state.topPlaces.length - 3,
                                  ),
                                ),
                              ] else ...[
                                // Moins de 3 lieux classés : afficher une liste directe
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final rank = index + 1;
                                      final place = state.topPlaces[index];
                                      return TopPlaceTile(place: place, rank: rank);
                                    },
                                    childCount: state.topPlaces.length,
                                  ),
                                ),
                              ],
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 40),
                              ),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
