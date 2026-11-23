import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../shared/models/place.dart';

/// Widget affichant le podium des 3 meilleurs lieux TOP MOBI
class PodiumWidget extends StatelessWidget {
  final List<Place> topThree;

  const PodiumWidget({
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
                    place: second,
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
                    place: first,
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
                    place: third,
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
    required Place place,
    required int rank,
    required double stepHeight,
    required Color medalColor,
    required String medalLabel,
    bool isChampion = false,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => context.push(RouteNames.placeDetailPath(place.id)),
      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Couronne pour le champion
          if (isChampion)
            const Icon(Icons.workspace_premium_rounded,
                color: AppColors.badgeGold, size: 28),

          // Avatar / Miniature du lieu
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: isChampion ? 68 : 56,
                height: isChampion ? 68 : 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: medalColor, width: isChampion ? 3 : 2),
                  boxShadow: [
                    BoxShadow(
                      color: medalColor.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: place.coverImageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: place.coverImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: AppColors.neutral200),
                          errorWidget: (_, __, ___) => _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),
              ),

              // Badge médaille
              Positioned(
                bottom: -8,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: medalColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      medalLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Nom du lieu
          Text(
            place.name,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),

          // Note moyenne ⭐
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 14, color: AppColors.accent),
              const SizedBox(width: 2),
              Text(
                place.averageRating > 0
                    ? place.averageRating.toStringAsFixed(1)
                    : '4.8',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Marche du podium
          Container(
            height: stepHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isChampion
                    ? [AppColors.primary, AppColors.primaryDark]
                    : [
                        medalColor.withValues(alpha: 0.7),
                        medalColor.withValues(alpha: 0.9),
                      ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w900,
                  fontSize: isChampion ? 26 : 20,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: AppColors.primary,
      child: const Center(
        child: Icon(Icons.place_rounded, color: Colors.white, size: 24),
      ),
    );
  }
}
