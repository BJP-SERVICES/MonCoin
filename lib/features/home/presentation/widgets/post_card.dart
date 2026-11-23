import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:video_player/video_player.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/member_action_sheet.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/content_report.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../messaging/data/services/chat_service.dart';
import '../../../moderation/presentation/widgets/report_dialog.dart';
import '../providers/feed_notifier.dart';
import '../../data/services/interaction_service.dart';
import 'comments_sheet.dart';

class PostCard extends ConsumerStatefulWidget {
  final Post post;

  const PostCard({super.key, required this.post});

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  int _currentMediaIndex = 0;
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final isAuth = ref.watch(isAuthenticatedProvider);
    final timeStr = timeago.format(post.createdAt, locale: 'fr');

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppDimensions.paddingPageH,
        vertical: 8,
      ),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
        side: const BorderSide(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. EN-TÊTE AUTEUR ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primarySurface,
                  backgroundImage: post.author?.avatarUrl != null
                      ? CachedNetworkImageProvider(post.author!.avatarUrl!)
                      : null,
                  child: post.author?.avatarUrl == null
                      ? Text(
                          post.author?.displayName.isNotEmpty == true
                              ? post.author!.displayName[0].toUpperCase()
                              : 'M',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.author?.displayName ?? 'Membre MOBI',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (post.author?.isVerified == true) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded,
                                size: 14, color: AppColors.primary),
                          ],
                        ],
                      ),
                      Text(
                        '${post.city.isNotEmpty ? '${post.city} • ' : ''}$timeStr',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Badge du lieu
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.place_rounded, size: 12, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        post.placeName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (post.author != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    color: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Écrire à ${post.author!.displayName}',
                    onPressed: () async {
                      if (!isAuth) {
                        MemberActionSheet.show(context, featureTitle: 'la messagerie privée');
                        return;
                      }
                      final currentUserId = ref.read(currentProfileProvider)?.id;
                      if (currentUserId == post.author!.id) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Il s\'agit de votre propre publication.')),
                        );
                        return;
                      }
                      try {
                        final convId = await ChatService.instance.getOrCreateConversation(post.author!.id);
                        if (context.mounted) {
                          context.push('/messages/$convId');
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Impossible de démarrer la discussion: $e')),
                          );
                        }
                      }
                    },
                  ),
                ],
                // Menu options (Signalement Phase 8)
                IconButton(
                  icon: const Icon(Icons.more_vert_rounded, size: 18),
                  color: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Options',
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                      ),
                      builder: (ctx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.flag_outlined, color: AppColors.error),
                              title: const Text('Signaler cette publication', style: TextStyle(fontFamily: 'Poppins')),
                              onTap: () {
                                Navigator.pop(ctx);
                                if (!isAuth) {
                                  MemberActionSheet.show(context, featureTitle: 'le signalement');
                                  return;
                                }
                                ReportDialog.show(
                                  context,
                                  targetType: ReportTargetType.post,
                                  targetId: post.id,
                                  targetTitle: post.title,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // ── 2. CARROUSEL DES MÉDIAS ────────────────────────────
          if (post.media.isNotEmpty) ...[
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                SizedBox(
                  height: 340,
                  child: PageView.builder(
                    itemCount: post.media.length,
                    onPageChanged: (idx) => setState(() => _currentMediaIndex = idx),
                    itemBuilder: (ctx, idx) {
                      final media = post.media[idx];
                      if (media.isVideo) {
                        return _VideoPlayerWidget(url: media.url);
                      }
                      return CachedNetworkImage(
                        imageUrl: media.url,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (_, __) => Container(
                          color: AppColors.surfaceVariant,
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.surfaceVariant,
                          child: const Icon(Icons.broken_image_rounded, size: 40),
                        ),
                      );
                    },
                  ),
                ),
                // Indicateur de points si multiples médias
                if (post.media.length > 1)
                  Positioned(
                    bottom: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        post.media.length,
                        (i) => Container(
                          width: _currentMediaIndex == i ? 8 : 6,
                          height: _currentMediaIndex == i ? 8 : 6,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentMediaIndex == i
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],

          // ── 3. BARRE D'ACTIONS SOCIALES ────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                // J'aime
                IconButton(
                  icon: Icon(
                    post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: post.isLiked ? AppColors.like : AppColors.neutral700,
                    size: 24,
                  ),
                  onPressed: () {
                    if (!isAuth) {
                      MemberActionSheet.show(context, featureTitle: 'Aimer une publication');
                      return;
                    }
                    ref.read(feedProvider.notifier).toggleLike(post.id);
                  },
                ),
                Text(
                  post.likesCount.toString(),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(width: 12),

                // Commentaires
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 22, color: AppColors.neutral700),
                  onPressed: () {
                    CommentsSheet.show(context, postId: post.id, placeName: post.placeName);
                  },
                ),
                Text(
                  post.commentsCount.toString(),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(width: 12),

                // Partager
                IconButton(
                  icon: const Icon(Icons.share_outlined, size: 22, color: AppColors.neutral700),
                  onPressed: () => InteractionService.instance.sharePost(post),
                ),

                const Spacer(),

                // Favoris
                IconButton(
                  icon: Icon(
                    post.isFavorited ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: post.isFavorited ? AppColors.favorite : AppColors.neutral700,
                    size: 24,
                  ),
                  onPressed: () {
                    if (!isAuth) {
                      MemberActionSheet.show(context, featureTitle: 'Enregistrer dans vos favoris');
                      return;
                    }
                    ref.read(feedProvider.notifier).toggleFavorite(post.id);
                  },
                ),
              ],
            ),
          ),

          // ── 4. TITRE ET DESCRIPTION ────────────────────────────
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  post.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                if (post.description != null && post.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    post.description!,
                    maxLines: _isExpanded ? null : 2,
                    overflow: _isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary.withValues(alpha: 0.85),
                      height: 1.3,
                    ),
                  ),
                  if (post.description!.length > 90)
                    GestureDetector(
                      onTap: () => setState(() => _isExpanded = !_isExpanded),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          _isExpanded ? 'Moins' : 'Plus',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
  }

// ── Widget Lecteur Vidéo Inline ──────────────────────────────────
class _VideoPlayerWidget extends StatefulWidget {
  final String url;
  const _VideoPlayerWidget({required this.url});

  @override
  State<_VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<_VideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.setLooping(true);
        }
      }).catchError((_) {
        if (mounted) setState(() => _hasError = true);
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        color: Colors.black12,
        child: const Center(
          child: Icon(Icons.error_outline_rounded, color: AppColors.error, size: 36),
        ),
      );
    }

    if (!_initialized) {
      return Container(
        color: Colors.black12,
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _controller.value.isPlaying ? _controller.pause() : _controller.play();
        });
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller),
          ),
          if (!_controller.value.isPlaying)
            Container(
              decoration: const BoxDecoration(
                color: Colors.black45,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(12),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
            ),
        ],
      ),
    );
  }
}
