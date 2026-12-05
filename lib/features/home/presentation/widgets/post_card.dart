import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/widgets/member_action_sheet.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/post_media.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../../shared/models/content_report.dart';
import '../../../auth/data/services/profile_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../profile/presentation/providers/follow_provider.dart';
import '../../../messaging/data/services/chat_service.dart';
import '../../../moderation/presentation/widgets/report_dialog.dart';
import '../providers/feed_notifier.dart';
import '../../data/services/interaction_service.dart';
import 'comments_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PostCard extends ConsumerStatefulWidget {
  final Post post;
  final VoidCallback? onPostDeleted;

  const PostCard({
    super.key,
    required this.post,
    this.onPostDeleted,
  });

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
    final currentProfile = ref.watch(currentProfileProvider);
    final currentUserId = currentProfile?.id ?? Supabase.instance.client.auth.currentUser?.id;
    final isAuthor = currentUserId != null && (post.userId == currentUserId || post.author?.id == currentUserId);
    final isAdminOrMod = currentProfile != null &&
        (currentProfile.role == 'super_admin' || currentProfile.role == 'moderator' || currentProfile.role == 'admin');
    final canDelete = isAuthor || isAdminOrMod;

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
                GestureDetector(
                  onTap: () {
                    if (post.author != null) {
                      _showAuthorProfileSheet(context, post.author!);
                    }
                  },
                  child: CircleAvatar(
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
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (post.author != null) {
                        _showAuthorProfileSheet(context, post.author!);
                      }
                    },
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
                ),
                // Badge interactif du lieu & localisation
                InkWell(
                  onTap: () => _showLocationSheet(context, post),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.place_rounded, size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(
                            post.placeName,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (post.author != null) ...[
                  // Bouton Suivre / Abonné directement visible sur le post
                  if (ref.watch(currentProfileProvider)?.id != post.author!.id) ...[
                    const SizedBox(width: 4),
                    _InlineFollowButton(
                      authorId: post.author!.id,
                      authorName: post.author!.displayName,
                    ),
                  ],
                  const SizedBox(width: 2),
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
                // Menu options (Signalement & Suppression Phase 9)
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
                            if (canDelete)
                              ListTile(
                                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                title: Text(
                                  isAdminOrMod && !isAuthor ? 'Supprimer (Modération)' : 'Supprimer la publication',
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  _confirmDeletePost(context, post, isAuthor: isAuthor);
                                },
                              ),
                            if (!isAuthor)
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
            Builder(
              builder: (context) {
                final isVideoPost = post.media.first.isVideo;
                return Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    SizedBox(
                      height: isVideoPost ? 520 : 340,
                      child: PageView.builder(
                        itemCount: post.media.length,
                        onPageChanged: (idx) => setState(() => _currentMediaIndex = idx),
                        itemBuilder: (ctx, idx) {
                          final media = post.media[idx];
                          if (media.isVideo) {
                            return _VideoPlayerWidget(
                              url: media.url,
                              onDoubleTapLike: () {
                                if (!isAuth) {
                                  MemberActionSheet.show(context, featureTitle: 'Aimer une vidéo');
                                  return;
                                }
                                ref.read(feedProvider.notifier).doubleTapLike(post.id);
                              },
                            );
                          }
                          return _PhotoCarouselItem(
                            imageUrl: media.url,
                            onTap: () => _openFullScreenGallery(context, post.media, idx),
                            onDoubleTapLike: () {
                              if (!isAuth) {
                                MemberActionSheet.show(context, featureTitle: 'Aimer une photo');
                                return;
                              }
                              ref.read(feedProvider.notifier).doubleTapLike(post.id);
                            },
                          );
                        },
                      ),
                    ),

                    // Dégradé bas lisible + Titre/Description pour les vidéos (style TikTok)
                    if (isVideoPost)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 46,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 36, 76, 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.72),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  post.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                  ),
                                ),
                                if (post.description != null && post.description!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    post.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12.5,
                                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Barre d'actions VERTICALE à droite (style TikTok) pour les vidéos
                    if (isVideoPost)
                      Positioned(
                        right: 10,
                        bottom: 64,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // J'aime
                            _VerticalVideoActionButton(
                              icon: post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: post.isLiked ? AppColors.like : Colors.white,
                              label: post.likesCount.toString(),
                              onTap: () {
                                if (!isAuth) {
                                  MemberActionSheet.show(context, featureTitle: 'Aimer une vidéo');
                                  return;
                                }
                                ref.read(feedProvider.notifier).toggleLike(post.id);
                              },
                            ),
                            const SizedBox(height: 16),

                            // Commentaires
                            _VerticalVideoActionButton(
                              icon: Icons.chat_bubble_rounded,
                              color: Colors.white,
                              label: post.commentsCount.toString(),
                              onTap: () {
                                CommentsSheet.show(context, postId: post.id, placeName: post.placeName);
                              },
                            ),
                            const SizedBox(height: 16),

                            // S'enregistrer (uniquement si l'auteur a autorisé l'enregistrement)
                            if (post.allowDownload) ...[
                              _VerticalVideoActionButton(
                                icon: post.isFavorited ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                color: post.isFavorited ? AppColors.accent : Colors.white,
                                label: 'Enregistrer',
                                onTap: () async {
                                  if (!isAuth) {
                                    MemberActionSheet.show(context, featureTitle: 'Enregistrer une vidéo');
                                    return;
                                  }
                                  ref.read(feedProvider.notifier).toggleFavorite(post.id);
                                  final videoUrl = post.media.first.url;
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          post.isFavorited
                                              ? 'Retiré des favoris'
                                              : 'Vidéo enregistrée dans vos favoris !',
                                        ),
                                        action: !post.isFavorited
                                            ? SnackBarAction(
                                                label: 'Télécharger',
                                                textColor: AppColors.accent,
                                                onPressed: () {
                                                  launchUrl(
                                                    Uri.parse(videoUrl),
                                                    mode: LaunchMode.externalApplication,
                                                  );
                                                },
                                              )
                                            : null,
                                      ),
                                    );
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Partager
                            _VerticalVideoActionButton(
                              icon: Icons.share_rounded,
                              color: Colors.white,
                              label: 'Partager',
                              onTap: () => InteractionService.instance.sharePost(post),
                            ),
                          ],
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
                );
              },
            ),
          ],

          // ── 3. BARRE D'ACTIONS SOCIALES (pour les photos) ──────
          if (post.media.isEmpty || !post.media.first.isVideo) ...[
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
        ],
      ),
    );
  }

  void _openFullScreenGallery(BuildContext context, List<PostMedia> mediaList, int initialIndex) {
    // Filter only images
    final images = mediaList.where((m) => m.isImage).toList();
    final adjustedIndex = initialIndex.clamp(0, images.length - 1);
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => _FullScreenGallery(
          images: images,
          initialIndex: adjustedIndex,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _showLocationSheet(BuildContext context, Post post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _LocationDetailSheet(post: post),
    );
  }

  void _confirmDeletePost(BuildContext context, Post post, {required bool isAuthor}) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Supprimer la publication ?',
                style: TextStyle(fontFamily: 'Poppins', fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          isAuthor
              ? 'Cette action est irréversible. Votre publication, ses photos et ses commentaires seront définitivement supprimés.'
              : 'En tant que modérateur/administrateur, cette action supprimera définitivement cette publication de la plateforme MOBI.',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Annuler', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              try {
                await ref.read(feedProvider.notifier).deletePost(
                      post.id,
                      postAuthorId: post.userId,
                    );
                widget.onPostDeleted?.call();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Publication supprimée avec succès.'),
                      backgroundColor: AppColors.textPrimary,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la suppression: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _openAvatarFullScreen(BuildContext context, String? avatarUrl, String displayName) {
    if (avatarUrl == null || avatarUrl.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(displayName),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: CachedNetworkImage(
                imageUrl: avatarUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                ),
                errorWidget: (_, __, ___) => const Icon(
                  Icons.broken_image_rounded,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAuthorProfileSheet(BuildContext context, UserProfile author) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AuthorProfileSheetContent(
        author: author,
        onOpenAvatar: (url, name) => _openAvatarFullScreen(context, url, name),
      ),
    );
  }
}

// ── Feuille de Profil Auteur avec Abonnements & Chat Direct ──────
class _AuthorProfileSheetContent extends ConsumerStatefulWidget {
  final UserProfile author;
  final void Function(String? url, String name) onOpenAvatar;

  const _AuthorProfileSheetContent({
    required this.author,
    required this.onOpenAvatar,
  });

  @override
  ConsumerState<_AuthorProfileSheetContent> createState() => _AuthorProfileSheetContentState();
}

class _AuthorProfileSheetContentState extends ConsumerState<_AuthorProfileSheetContent> {
  int _followersDelta = 0;

  @override
  Widget build(BuildContext context) {
    final author = widget.author;
    final isAuth = ref.watch(isAuthenticatedProvider);
    final myProfile = ref.watch(currentProfileProvider);
    final isMe = myProfile != null && myProfile.id == author.id;
    final followState = ref.watch(followNotifierProvider(author.id));

    final displayedFollowers = (author.followersCount + _followersDelta).clamp(0, 999999);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            GestureDetector(
              onTap: () => widget.onOpenAvatar(author.avatarUrl, author.displayName),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: AppColors.primarySurface,
                    backgroundImage: author.avatarUrl != null
                        ? CachedNetworkImageProvider(author.avatarUrl!)
                        : null,
                    child: author.avatarUrl == null
                        ? Text(
                            author.displayName.isNotEmpty ? author.displayName[0].toUpperCase() : 'M',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.primary),
                          )
                        : null,
                  ),
                  if (author.avatarUrl != null)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.zoom_in_rounded, size: 16, color: Colors.white),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  author.displayName,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                ),
                if (author.isVerified) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified_rounded, size: 18, color: AppColors.primary),
                ],
              ],
            ),
            Text(
              '@${author.username}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (author.bio != null && author.bio!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                author.bio!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 16),
            FutureBuilder<UserProfile?>(
              future: ProfileService.instance.getProfileById(author.id),
              builder: (context, snapshot) {
                final live = snapshot.data;
                final postsCount = live?.postsCount ?? author.postsCount;
                final int followersCount = live != null
                    ? (live.followersCount + _followersDelta).clamp(0, 999999)
                    : displayedFollowers;
                final followingCount = live?.followingCount ?? author.followingCount;
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Publications', postsCount),
                      Container(height: 24, width: 1, color: AppColors.border),
                      _buildStatColumn('Abonnés', followersCount),
                      Container(height: 24, width: 1, color: AppColors.border),
                      _buildStatColumn('Abonnements', followingCount),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                // 1. Bouton Suivre / Abonné(e) (si non soi-même)
                if (!isMe) ...[
                  Expanded(
                    child: followState.isFollowing
                        ? OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text('Abonné(e)'),
                            onPressed: () async {
                              if (!isAuth) {
                                MemberActionSheet.show(context, featureTitle: 'la gestion des abonnements');
                                return;
                              }
                              setState(() => _followersDelta -= 1);
                              try {
                                await ref.read(followNotifierProvider(author.id).notifier).toggleFollow();
                              } catch (_) {
                                if (mounted) setState(() => _followersDelta += 1);
                              }
                            },
                          )
                        : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.person_add_rounded, size: 18),
                            label: const Text('Suivre'),
                            onPressed: () async {
                              if (!isAuth) {
                                MemberActionSheet.show(context, featureTitle: 's\'abonner à un membre');
                                return;
                              }
                              setState(() => _followersDelta += 1);
                              try {
                                await ref.read(followNotifierProvider(author.id).notifier).toggleFollow();
                              } catch (_) {
                                if (mounted) setState(() => _followersDelta -= 1);
                              }
                            },
                          ),
                  ),
                  const SizedBox(width: 10),
                ],

                // 2. Bouton Message Privé
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isMe ? AppColors.primary : AppColors.surfaceVariant,
                      foregroundColor: isMe ? Colors.white : AppColors.textPrimary,
                      elevation: isMe ? 2 : 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: Text(isMe ? 'Mes Messages' : 'Message'),
                    onPressed: () async {
                      Navigator.pop(context);
                      if (!isAuth) {
                        MemberActionSheet.show(context, featureTitle: 'la messagerie privée');
                        return;
                      }
                      if (isMe) {
                        context.push('/messages');
                        return;
                      }
                      try {
                        final convId = await ChatService.instance.getOrCreateConversation(author.id);
                        if (context.mounted) {
                          context.push('/messages/$convId');
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Impossible d\'ouvrir la discussion : $e')),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),

                // 3. Bouton Fermer
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceVariant,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Fermer',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, int value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

// ── Animation de Cœur TikTok (Pulsation + Fondu) ─────────────────
class _TikTokHeartOverlay extends StatefulWidget {
  const _TikTokHeartOverlay();

  @override
  State<_TikTokHeartOverlay> createState() => _TikTokHeartOverlayState();
}

class _TikTokHeartOverlayState extends State<_TikTokHeartOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.2, end: 1.2), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 40),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_controller);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 110,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Item Photo du Carrousel avec double tap TikTok ──────────────
class _PhotoCarouselItem extends StatefulWidget {
  final String imageUrl;
  final VoidCallback onTap;
  final VoidCallback onDoubleTapLike;

  const _PhotoCarouselItem({
    required this.imageUrl,
    required this.onTap,
    required this.onDoubleTapLike,
  });

  @override
  State<_PhotoCarouselItem> createState() => _PhotoCarouselItemState();
}

class _PhotoCarouselItemState extends State<_PhotoCarouselItem> {
  bool _showHeart = false;

  void _handleDoubleTap() {
    setState(() => _showHeart = true);
    widget.onDoubleTapLike();
    Future.delayed(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: widget.imageUrl,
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
          ),
          if (_showHeart) const _TikTokHeartOverlay(),
        ],
      ),
    );
  }
}

// ── Widget Lecteur Vidéo Vertical Immersif Style TikTok ────────
class _VideoPlayerWidget extends StatefulWidget {
  final String url;
  final VoidCallback? onDoubleTapLike;

  const _VideoPlayerWidget({
    required this.url,
    this.onDoubleTapLike,
  });

  @override
  State<_VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<_VideoPlayerWidget> with SingleTickerProviderStateMixin {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _isMuted = false;
  bool _manuallyPaused = false;
  bool _showCenterPlayPause = false;
  bool _showHeartAnimation = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.setLooping(true);
          _controller.addListener(_onVideoUpdate);
        }
      }).catchError((_) {
        if (mounted) setState(() => _hasError = true);
      });
  }

  void _onVideoUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onVideoUpdate);
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_initialized) return;
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
        _manuallyPaused = true;
      } else {
        _controller.play();
        _manuallyPaused = false;
      }
      _showCenterPlayPause = true;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _showCenterPlayPause = false;
        });
      }
    });
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
      _controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  void _handleDoubleTap() {
    setState(() {
      _showHeartAnimation = true;
    });
    widget.onDoubleTapLike?.call();
    Future.delayed(const Duration(milliseconds: 750), () {
      if (mounted) {
        setState(() => _showHeartAnimation = false);
      }
    });
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        color: Colors.black87,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded, color: AppColors.error, size: 40),
              SizedBox(height: 8),
              Text(
                'Impossible de lire cette vidéo',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    if (!_initialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
        ),
      );
    }

    final position = _controller.value.position;
    final duration = _controller.value.duration;
    final isPlaying = _controller.value.isPlaying;

    return VisibilityDetector(
      key: Key('video_vis_${widget.url}'),
      onVisibilityChanged: (info) {
        if (!_initialized || !mounted) return;
        final visibleFraction = info.visibleFraction;
        if (visibleFraction >= 0.6) {
          // Lecture automatique réactive à l'entrée à l'écran
          if (!_manuallyPaused && !_controller.value.isPlaying) {
            _controller.play();
          }
        } else if (visibleFraction < 0.35) {
          // Pause automatique dès qu'on fait défiler hors de l'écran
          if (_controller.value.isPlaying) {
            _controller.pause();
          }
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _togglePlayPause,
        onDoubleTap: _handleDoubleTap,
        child: Container(
          color: Colors.black,
          child: Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [
              // 1. Vidéo plein écran sans bandes noires (style TikTok BoxFit.cover)
              // IgnorePointer est crucial sur le Web pour que le clic atteigne GestureDetector
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _controller.value.size.width > 0 ? _controller.value.size.width : 360,
                    height: _controller.value.size.height > 0 ? _controller.value.size.height : 640,
                    child: IgnorePointer(
                      child: VideoPlayer(_controller),
                    ),
                  ),
                ),
              ),

              // 2. Cœur animé au double tap (TikTok like)
              if (_showHeartAnimation)
                const _TikTokHeartOverlay(),

              // 3. Indicateur central Play / Pause éphémère
              if (_showCenterPlayPause || !isPlaying)
                Center(
                  child: AnimatedOpacity(
                    opacity: (!isPlaying || _showCenterPlayPause) ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Icon(
                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ),
                ),

              // 4. Bouton Son en haut à droite (TikTok style)
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: _toggleMute,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),

              // 5. Barre de progression réactive et boutons marche / arrêt / avance en bas
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          // Bouton Marche / Arrêt
                          IconButton(
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: _togglePlayPause,
                            tooltip: isPlaying ? 'Pause' : 'Lire',
                          ),
                          const SizedBox(width: 8),
                          // Bouton Reculer 10s
                          IconButton(
                            icon: const Icon(
                              Icons.replay_10_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              final newPos = position - const Duration(seconds: 10);
                              _controller.seekTo(
                                newPos < Duration.zero ? Duration.zero : newPos,
                              );
                            },
                            tooltip: 'Reculer 10s',
                          ),
                          const SizedBox(width: 8),
                          // Bouton Avancer 10s
                          IconButton(
                            icon: const Icon(
                              Icons.forward_10_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              final newPos = position + const Duration(seconds: 10);
                              _controller.seekTo(
                                newPos > duration ? duration : newPos,
                              );
                            },
                            tooltip: 'Avancer 10s',
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _formatDuration(position),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                                activeTrackColor: AppColors.primary,
                                inactiveTrackColor: Colors.white24,
                                thumbColor: AppColors.primary,
                              ),
                              child: Slider(
                                value: duration.inMilliseconds > 0
                                    ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                                    : 0.0,
                                onChanged: (val) {
                                  final newPos = Duration(
                                    milliseconds: (val * duration.inMilliseconds).round(),
                                  );
                                  _controller.seekTo(newPos);
                                },
                              ),
                            ),
                          ),
                          Text(
                            _formatDuration(duration),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Feuille modale de localisation & itinéraire ──────────────────
class _LocationDetailSheet extends StatefulWidget {
  final Post post;
  const _LocationDetailSheet({required this.post});

  @override
  State<_LocationDetailSheet> createState() => _LocationDetailSheetState();
}

class _LocationDetailSheetState extends State<_LocationDetailSheet> {
  String? _distanceText;
  bool _loadingDistance = true;

  @override
  void initState() {
    super.initState();
    _calculateDistance();
  }

  Future<void> _calculateDistance() async {
    final post = widget.post;
    double? destLat = post.latitude;
    double? destLng = post.longitude;

    if ((destLat == null || destLng == null) && post.city.isNotEmpty) {
      final cityCoords = LocationService.cameroonCityCoordinates[post.city];
      if (cityCoords != null) {
        destLat = cityCoords[0];
        destLng = cityCoords[1];
      }
    }

    if (destLat == null || destLng == null) {
      if (mounted) setState(() => _loadingDistance = false);
      return;
    }

    final loc = await LocationService.instance.getCurrentLocation();
    if (mounted) {
      setState(() {
        if (loc != null) {
          final meters = LocationService.instance.calculateDistanceMeters(
            loc.latitude,
            loc.longitude,
            destLat!,
            destLng!,
          );
          _distanceText = LocationService.instance.formatDistance(meters);
        }
        _loadingDistance = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    double? destLat = post.latitude;
    double? destLng = post.longitude;

    if ((destLat == null || destLng == null) && post.city.isNotEmpty) {
      final cityCoords = LocationService.cameroonCityCoordinates[post.city];
      if (cityCoords != null) {
        destLat = cityCoords[0];
        destLng = cityCoords[1];
      }
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.place_rounded, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.placeName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      Text(
                        post.city,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Distance calculée en direct
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.near_me_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _loadingDistance
                          ? 'Calcul de la distance depuis votre position...'
                          : (_distanceText != null
                              ? 'Distance actuelle : $_distanceText de vous'
                              : 'Coordonnées : ${destLat?.toStringAsFixed(4) ?? "?"}, ${destLng?.toStringAsFixed(4) ?? "?"}'),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Boutons d'actions
            Row(
              children: [
                if (destLat != null && destLng != null) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Itinéraire GPS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        LocationService.instance.openDirections(
                          latitude: destLat!,
                          longitude: destLng!,
                          placeName: '${post.placeName}, ${post.city}',
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.map_rounded),
                    label: const Text('Voir sur la carte'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.go(RouteNames.explore);
                    },
                  ),
                ),
              ],
            ),
            if (post.placeId != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Consulter la fiche complète du lieu'),
                  onPressed: () {
                    Navigator.pop(context);
                    context.push(RouteNames.placeDetailPath(post.placeId!));
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Visionneuse Photo Plein Écran ────────────────────────────────
class _FullScreenGallery extends StatefulWidget {
  final List<PostMedia> images;
  final int initialIndex;

  const _FullScreenGallery({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // PageView avec InteractiveViewer pour chaque photo
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final media = widget.images[index];
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: media.url,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    placeholder: (_, __) => const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    ),
                    errorWidget: (_, __, ___) => const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_rounded, color: Colors.white54, size: 48),
                          SizedBox(height: 8),
                          Text(
                            "Impossible de charger l'image",
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Barre Supérieure (Fermer + Compteur)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  if (widget.images.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_currentIndex + 1} / ${widget.images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton d'action vertical (style TikTok) superposé à droite sur les vidéos
class _VerticalVideoActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _VerticalVideoActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.42),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 26,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton Suivre / Abonné directement affiché dans l'en-tête d'une publication
class _InlineFollowButton extends ConsumerWidget {
  final String authorId;
  final String authorName;

  const _InlineFollowButton({
    required this.authorId,
    required this.authorName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(isAuthenticatedProvider);
    final followState = ref.watch(followNotifierProvider(authorId));

    return InkWell(
      onTap: () async {
        if (!isAuth) {
          MemberActionSheet.show(context, featureTitle: "l'abonnement aux membres");
          return;
        }
        try {
          final nowFollowing = await ref
              .read(followNotifierProvider(authorId).notifier)
              .toggleFollow();
          ref.read(authProvider.notifier).refreshProfile();
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  nowFollowing
                      ? 'Vous suivez maintenant $authorName'
                      : 'Vous ne suivez plus $authorName',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Erreur : $e')),
            );
          }
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: followState.isFollowing
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          border: followState.isFollowing
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.45))
              : null,
        ),
        child: Text(
          followState.isFollowing ? 'Abonné' : 'Suivre',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: followState.isFollowing ? AppColors.primary : Colors.white,
          ),
        ),
      ),
    );
  }
}
