import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../explore/data/services/explore_service.dart';
import '../providers/top_mobi_notifier.dart';
import '../widgets/podium_widget.dart';
import '../widgets/post_podium_widget.dart';
import '../widgets/top_place_tile.dart';
import '../widgets/top_post_tile.dart';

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
            // ── Onglets principaux : Lieux Phares vs Top Publications ──
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingPageH,
                vertical: 6,
              ),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    // Onglet Lieux Phares
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          ref.read(topMobiProvider.notifier).setTab(TopMobiTab.places);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: state.activeTab == TopMobiTab.places
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.place_rounded,
                                  size: 16,
                                  color: state.activeTab == TopMobiTab.places
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : AppColors.textSecondary),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Lieux Phares',
                                  style: TextStyle(
                                    color: state.activeTab == TopMobiTab.places
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : AppColors.textPrimary),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Onglet Top Publications (par likes réels)
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          ref.read(topMobiProvider.notifier).setTab(TopMobiTab.posts);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: state.activeTab == TopMobiTab.posts
                                ? AppColors.error
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 16,
                                  color: state.activeTab == TopMobiTab.posts
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : AppColors.textSecondary),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Top Publications',
                                  style: TextStyle(
                                    color: state.activeTab == TopMobiTab.posts
                                        ? Colors.white
                                        : (isDark ? Colors.white70 : AppColors.textPrimary),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),

            // ── Sélecteur de villes du Cameroun ─────────────────
            SizedBox(
              height: 36,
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

            // ── Sélecteur horizontal de catégories (avec retour Toutes garanti) ──
            categoriesAsync.when(
              data: (categories) {
                return SizedBox(
                  height: 38,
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
              loading: () => const SizedBox(height: 38),
              error: (_, __) => const SizedBox(height: 38),
            ),
            const SizedBox(height: 8),

            // ── Contenu principal : Lieux ou Publications ──────────
            Expanded(
              child: ResponsiveCenter(
                maxWidth: 760,
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.activeTab == TopMobiTab.places
                        ? _buildPlacesTab(context, ref, state, theme, isDark)
                        : _buildPostsTab(context, ref, state, theme, isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Onglet des Lieux classés par note et popularité
  Widget _buildPlacesTab(
    BuildContext context,
    WidgetRef ref,
    TopMobiState state,
    ThemeData theme,
    bool isDark,
  ) {
    if (state.topPlaces.isEmpty) {
      return RefreshIndicator(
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
      );
    }

    return RefreshIndicator(
      onRefresh: ref.read(topMobiProvider.notifier).refresh,
      child: CustomScrollView(
        slivers: [
          // Podium TOP 3 des Lieux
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
    );
  }

  /// Onglet des Publications classées par likes réels
  Widget _buildPostsTab(
    BuildContext context,
    WidgetRef ref,
    TopMobiState state,
    ThemeData theme,
    bool isDark,
  ) {
    if (state.topPosts.isEmpty) {
      return RefreshIndicator(
        onRefresh: ref.read(topMobiProvider.notifier).refresh,
        child: ListView(
          children: [
            const SizedBox(height: 80),
            MobiEmptyState(
              icon: Icons.local_fire_department_outlined,
              title: 'Aucune publication populaire',
              subtitle: 'Les publications les plus aimées dans cette ville s\'afficheront ici.',
              actionLabel: 'Réinitialiser les filtres',
              onAction: () {
                ref.read(topMobiProvider.notifier).selectCity('Toutes');
                ref.read(topMobiProvider.notifier).selectCategory(null);
              },
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: ref.read(topMobiProvider.notifier).refresh,
      child: CustomScrollView(
        slivers: [
          // Podium TOP 3 des Publications les plus aimées
          if (state.topPosts.length >= 3) ...[
            SliverToBoxAdapter(
              child: PostPodiumWidget(
                topThree: state.topPosts.sublist(0, 3),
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
                    const Icon(
                      Icons.trending_up_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Publications tendances',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${state.topPosts.length - 3} autres publications',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final rank = index + 4;
                  final post = state.topPosts[index + 3];
                  return TopPostTile(post: post, rank: rank);
                },
                childCount: state.topPosts.length - 3,
              ),
            ),
          ] else ...[
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final rank = index + 1;
                  final post = state.topPosts[index];
                  return TopPostTile(post: post, rank: rank);
                },
                childCount: state.topPosts.length,
              ),
            ),
          ],
          const SliverToBoxAdapter(
            child: SizedBox(height: 40),
          ),
        ],
      ),
    );
  }
}
