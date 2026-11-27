import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/widgets/member_action_sheet.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../home/presentation/widgets/post_card.dart';
import '../../../top_mobi/presentation/widgets/rating_dialog.dart';
import '../../../../shared/models/place.dart';
import '../../data/services/explore_service.dart';
import '../providers/explore_notifier.dart';

class PlaceDetailScreen extends ConsumerWidget {
  final String placeId;

  const PlaceDetailScreen({
    super.key,
    required this.placeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(placeDetailsProvider(placeId));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAuth = ref.watch(isAuthenticatedProvider);

    return Scaffold(
      body: detailsAsync.when(
        data: (details) {
          if (details == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('Lieu introuvable.')),
            );
          }

          final place = details.place;
          final posts = details.posts;

          return CustomScrollView(
            slivers: [
              // ── Header avec Image / Galerie ─────────────────────
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (place.coverImageUrl != null)
                        GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => Scaffold(
                                  backgroundColor: Colors.black,
                                  appBar: AppBar(
                                    backgroundColor: Colors.black,
                                    foregroundColor: Colors.white,
                                    title: Text(place.name),
                                  ),
                                  body: Center(
                                    child: InteractiveViewer(
                                      minScale: 0.8,
                                      maxScale: 4.0,
                                      child: CachedNetworkImage(
                                        imageUrl: place.coverImageUrl!,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          child: CachedNetworkImage(
                            imageUrl: place.coverImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(color: AppColors.neutral200),
                            errorWidget: (_, __, ___) => _buildPlaceholder(place),
                          ),
                        )
                      else
                        _buildPlaceholder(place),

                      // Gradient assombrissant pour visibilité
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.4),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),

                      // Badges en bas de l'image
                      Positioned(
                        left: AppDimensions.paddingPageH,
                        right: AppDimensions.paddingPageH,
                        bottom: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (place.category != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  place.category!.nameFr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Text(
                              place.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins',
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Informations & Actions ─────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.paddingPageH),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ville & Adresse
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              place.address != null && place.address!.isNotEmpty
                                  ? '${place.address}, ${place.city}'
                                  : place.city,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark ? Colors.white70 : AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Boutons d'action (Itinéraire GPS + Publier)
                      Row(
                        children: [
                          if (place.latitude != null && place.longitude != null)
                            Expanded(
                              child: MobiButton.outlined(
                                label: 'Itinéraire',
                                icon: Icons.directions_rounded,
                                onPressed: () => _openGpsDirections(place.latitude!, place.longitude!),
                              ),
                            ),
                          if (place.latitude != null && place.longitude != null)
                            const SizedBox(width: 12),
                          Expanded(
                            child: MobiButton(
                              label: 'Partager une photo',
                              icon: Icons.add_photo_alternate_rounded,
                              onPressed: () {
                                if (!isAuth) {
                                  MemberActionSheet.show(
                                    context,
                                    featureTitle: 'Partager sur ce lieu',
                                  );
                                } else {
                                  context.push(RouteNames.publish);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // ── Section Note & Avis de la communauté ──────
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                          border: Border.all(
                            color: isDark ? AppColors.borderDark : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                // Note globale
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_rounded, color: Colors.white, size: 20),
                                      const SizedBox(width: 4),
                                      Text(
                                        place.averageRating > 0
                                            ? place.averageRating.toStringAsFixed(1)
                                            : '4.8',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          fontFamily: 'Poppins',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Note de la communauté',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'Poppins',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        place.reviewsCount > 0
                                            ? '${place.reviewsCount} avis enregistrés'
                                            : 'Classement TOP MOBI',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Bouton Noter sur toute la largeur (aéré et lisible)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(color: AppColors.primary),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.rate_review_outlined, size: 16),
                                label: const Text(
                                  'Donner mon avis sur ce lieu',
                                  style: TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                                ),
                                onPressed: () {
                                  if (!isAuth) {
                                    MemberActionSheet.show(
                                      context,
                                      featureTitle: 'Noter cet endroit',
                                    );
                                  } else {
                                    RatingSheet.show(
                                      context,
                                      placeId: place.id,
                                      placeName: place.name,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      const Divider(),
                      const SizedBox(height: 16),

                      // Titre Section Publications
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Publications de la communauté',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          Text(
                            '${posts.length}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (posts.isEmpty)
                        GestureDetector(
                          onTap: () {
                            if (!isAuth) {
                              MemberActionSheet.show(context, featureTitle: 'la publication');
                              return;
                            }
                            context.go(RouteNames.publish);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceDark : AppColors.cardBackground,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                              border: Border.all(
                                color: isDark ? AppColors.borderDark : AppColors.border,
                              ),
                            ),
                            child: Center(
                              child: Column(
                                children: [
                                  const Icon(Icons.camera_alt_outlined, size: 40, color: AppColors.primary),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Soyez le premier à publier une photo de ce lieu !',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.add_a_photo_rounded, size: 16, color: Colors.white),
                                        SizedBox(width: 6),
                                        Text(
                                          'Publier maintenant',
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Liste des Publications ─────────────────────────
              if (posts.isNotEmpty)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => PostCard(post: posts[index]),
                    childCount: posts.length,
                  ),
                ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 40),
              ),
            ],
          );
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Erreur : $err')),
        ),
      ),
    );
  }

  Widget _buildPlaceholder(Place place) {
    final defaultUrl = ExploreService.getDefaultCoverForCategory(
      categoryId: place.categoryId,
      city: place.city,
    );
    return CachedNetworkImage(
      imageUrl: defaultUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(color: AppColors.neutral200),
      errorWidget: (_, __, ___) => Container(
        color: AppColors.primary,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.place_rounded, size: 56, color: Colors.white70),
              const SizedBox(height: 8),
              Text(
                place.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openGpsDirections(double lat, double lng) async {
    await LocationService.instance.openDirections(
      latitude: lat,
      longitude: lng,
    );
  }
}
