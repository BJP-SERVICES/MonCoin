import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/member_action_sheet.dart';
import '../../../../core/widgets/mobi_app_bar.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../messaging/presentation/providers/notification_notifier.dart';
import '../providers/feed_notifier.dart';
import '../widgets/post_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Déclenche le chargement de la page suivante lorsqu'on atteint 85% de la liste
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.85) {
      ref.read(feedProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(isAuthenticatedProvider);
    final feedState = ref.watch(feedProvider);

    return Scaffold(
      appBar: MobiAppBar.withLogo(
        actions: [
          // Bouton Notifications avec badge
          Consumer(
            builder: (context, ref, _) {
              final unreadCount = isAuth ? ref.watch(unreadNotificationsCountProvider) : 0;
              return IconButton(
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount', style: const TextStyle(fontSize: 10, color: Colors.white)),
                  backgroundColor: AppColors.error,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
                tooltip: 'Notifications',
                onPressed: () {
                  if (isAuth) {
                    context.push(RouteNames.notifications);
                  } else {
                    MemberActionSheet.show(context, featureTitle: 'les notifications');
                  }
                },
              );
            },
          ),
          // Bouton Messagerie privée
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            tooltip: 'Messages',
            onPressed: () {
              if (isAuth) {
                context.push(RouteNames.conversations);
              } else {
                MemberActionSheet.show(context, featureTitle: 'la messagerie privée');
              }
            },
          ),
          // Conformément au cahier des charges : pas de barre de recherche pour le visiteur
          if (isAuth)
            IconButton(
              icon: const Icon(Icons.search_rounded),
              tooltip: 'Recherche',
              onPressed: () => context.go(RouteNames.explore),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Sélecteur horizontal de ville ─────────────────────────
          Container(
            height: 48,
            color: Theme.of(context).colorScheme.surface,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingPageH, vertical: 6),
              itemCount: AppStrings.cameroonCities.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, index) {
                final isAll = index == 0;
                final cityName = isAll ? null : AppStrings.cameroonCities[index - 1];
                final isSelected = feedState.selectedCity == cityName;

                return ChoiceChip(
                  label: Text(
                    isAll ? 'Tout le Cameroun' : cityName!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceVariant,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  showCheckmark: false,
                  onSelected: (_) {
                    ref.read(feedProvider.notifier).filterByCity(cityName);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),

          // ── Contenu du fil ─────────────────────────────────────────
          Expanded(
            child: feedState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => ref.read(feedProvider.notifier).refresh(),
                    color: AppColors.primary,
                    child: feedState.posts.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.6,
                                child: MobiEmptyState(
                                  icon: Icons.photo_camera_rounded,
                                  title: AppStrings.noPostsYet,
                                  subtitle: feedState.selectedCity != null
                                      ? 'Aucune publication trouvée pour ${feedState.selectedCity}.'
                                      : AppStrings.noPostsSubtitle,
                                  actionLabel: isAuth ? 'Publier une découverte' : null,
                                  onAction: isAuth ? () => context.go(RouteNames.publish) : null,
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: feedState.posts.length + (feedState.hasMore ? 1 : 0),
                            itemBuilder: (ctx, index) {
                              if (index == feedState.posts.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    ),
                                  ),
                                );
                              }

                              final post = feedState.posts[index];
                              return PostCard(key: ValueKey(post.id), post: post);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
