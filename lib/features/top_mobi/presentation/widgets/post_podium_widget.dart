import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../shared/models/post.dart';

/// Widget affichant le podium des 3 publications les plus aimées (TOP LIKES réels)
class PostPodiumWidget extends StatelessWidget {
  final List<Post> topThree;

  const PostPodiumWidget({
    super.key,
    required this.topThree,
  });

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    final first = topThree.isNotEmpty ? topThree[0] : null;
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingPageH,
        vertical: AppDimensions.spacingL,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2ème Place (Argent - Gauche)
          Expanded(
            child: second != null
                ? _buildPodiumColumn(
                    context: context,
                    post: second,
                    rank: 2,
                    stepHeight: 100,
                    medalColor: AppColors.badgeSilver,
                    medalLabel: '2',
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),

          // 1ère Place (Or - Centre)
          Expanded(
            child: first != null
                ? _buildPodiumColumn(
                    context: context,
                    post: first,
                    rank: 1,
                    stepHeight: 140,
                    medalColor: AppColors.badgeGold,
                    medalLabel: '1',
                    isChampion: true,
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),

          // 3ème Place (Bronze - Droite)
          Expanded(
            child: third != null
                ? _buildPodiumColumn(
                    context: context,
                    post: third,
                    rank: 3,
                    stepHeight: 75,
                    medalColor: AppColors.badgeBronze,
                    medalLabel: '3',
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn({
    required BuildContext context,
    required Post post,
    required int rank,
    required double stepHeight,
    required Color medalColor,
    required String medalLabel,
    bool isChampion = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final coverUrl = post.media.isNotEmpty ? post.media.first.url : null;

    return GestureDetector(
      onTap: () {
        final targetId = (post.placeId != null && post.placeId!.isNotEmpty)
            ? post.placeId!
            : post.id;
        context.push(RouteNames.placeDetailPath(targetId));
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Couronne pour le champion #1
          if (isChampion)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.badgeGold,
                size: 28,
              ),
            ),

          // Avatar / Image de la publication
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: isChampion ? 72 : 58,
                height: isChampion ? 72 : 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: medalColor,
                    width: isChampion ? 3 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: medalColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: coverUrl != null
                      ? CachedNetworkImage(
                          imageUrl: coverUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: isDark ? AppColors.surfaceVariantDark : AppColors.neutral200,
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: isDark ? AppColors.surfaceVariantDark : AppColors.neutral200,
                            child: const Icon(Icons.favorite_rounded, size: 24, color: AppColors.error),
                          ),
                        )
                      : Container(
                          color: isDark ? AppColors.surfaceVariantDark : AppColors.neutral200,
                          child: const Icon(Icons.photo_camera_rounded, size: 24),
                        ),
                ),
              ),
              // Badge Médaille (1, 2 ou 3)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: medalColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    medalLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Titre publication
          Text(
            post.title,
            style: TextStyle(
              fontSize: isChampion ? 11 : 10,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),

          // Ville
          Text(
            post.city,
            style: TextStyle(
              fontSize: 9,
              color: isDark ? Colors.white70 : AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 4),

          // Badge Likes réels
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.favorite_rounded, size: 10, color: AppColors.error),
                const SizedBox(width: 3),
                Text(
                  '${post.likesCount}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Socle du Podium
          Container(
            height: stepHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isChampion
                    ? [
                        AppColors.badgeGold.withValues(alpha: 0.85),
                        AppColors.badgeGold.withValues(alpha: 0.5),
                      ]
                    : rank == 2
                        ? [
                            AppColors.badgeSilver.withValues(alpha: 0.8),
                            AppColors.badgeSilver.withValues(alpha: 0.4),
                          ]
                        : [
                            AppColors.badgeBronze.withValues(alpha: 0.8),
                            AppColors.badgeBronze.withValues(alpha: 0.4),
                          ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              boxShadow: [
                BoxShadow(
                  color: medalColor.withValues(alpha: 0.2),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
