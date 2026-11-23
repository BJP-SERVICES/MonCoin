import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/member_action_sheet.dart';
import '../../../../shared/models/comment.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/comments_notifier.dart';
import '../providers/feed_notifier.dart';

/// Feuille modale affichant la liste des commentaires d'une publication
/// et permettant l'ajout instantané d'un nouveau commentaire.
class CommentsSheet extends ConsumerStatefulWidget {
  final String postId;
  final String placeName;

  const CommentsSheet({
    super.key,
    required this.postId,
    required this.placeName,
  });

  static void show(BuildContext context, {required String postId, required String placeName}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentsSheet(postId: postId, placeName: placeName),
    );
  }

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('fr', timeago.FrMessages());
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    final isAuth = ref.read(isAuthenticatedProvider);
    if (!isAuth) {
      MemberActionSheet.show(context, featureTitle: 'Commenter');
      return;
    }

    FocusScope.of(context).unfocus();
    _commentCtrl.clear();
    final notifier = ref.read(commentsProvider(widget.postId).notifier);
    final comment = await notifier.addComment(text);

    if (comment != null) {
      ref.read(feedProvider.notifier).incrementCommentsCount(widget.postId);
    } else {
      if (mounted) {
        final err = ref.read(commentsProvider(widget.postId)).error;
        MobiSnackbar.error(context, err ?? 'Impossible d\'envoyer le commentaire.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsState = ref.watch(commentsProvider(widget.postId));
    final isAuth = ref.watch(isAuthenticatedProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Poignée
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.neutral300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // En-tête
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingPageH),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Commentaires (${commentsState.comments.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),

          // Liste des commentaires
          Expanded(
            child: commentsState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : commentsState.comments.isEmpty
                    ? Center(
                        child: Text(
                          'Soyez le premier à commenter ce lieu !',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppDimensions.paddingPageH),
                        itemCount: commentsState.comments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (ctx, index) {
                          final comment = commentsState.comments[index];
                          return _CommentTile(
                            comment: comment,
                            isAuth: isAuth,
                            onVote: (targetVote) {
                              ref
                                  .read(commentsProvider(widget.postId).notifier)
                                  .voteComment(
                                    commentId: comment.id,
                                    targetVote: targetVote,
                                  );
                            },
                          );
                        },
                      ),
          ),

          // Champ de saisie
          Container(
            padding: EdgeInsets.only(
              left: AppDimensions.paddingPageH,
              right: AppDimensions.paddingPageH,
              top: 10,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitComment(),
                    decoration: InputDecoration(
                      hintText: isAuth
                          ? 'Ajouter un commentaire...'
                          : 'Connectez-vous pour commenter',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: commentsState.isSubmitting ? null : _submitComment,
                  icon: commentsState.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  final bool isAuth;
  final ValueChanged<int> onVote;

  const _CommentTile({
    required this.comment,
    required this.isAuth,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context) {
    final author = comment.author;
    final timeStr = timeago.format(comment.createdAt, locale: 'fr');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primarySurface,
          backgroundImage: author?.avatarUrl != null
              ? NetworkImage(author!.avatarUrl!)
              : null,
          child: author?.avatarUrl == null
              ? Text(
                  author?.displayName.isNotEmpty == true
                      ? author!.displayName[0].toUpperCase()
                      : 'M',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    author?.displayName ?? 'Membre MOBI',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    timeStr,
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                comment.content,
                style: const TextStyle(fontSize: 14, height: 1.3),
              ),
              const SizedBox(height: 6),
              // Boutons Pouce Haut (Aimer) et Pouce Bas (Ne pas aimer)
              Row(
                children: [
                  // Pouce Haut
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (!isAuth) {
                        MemberActionSheet.show(context, featureTitle: 'Aimer un commentaire');
                        return;
                      }
                      onVote(1);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            comment.isUpvoted
                                ? Icons.thumb_up_rounded
                                : Icons.thumb_up_outlined,
                            size: 15,
                            color: comment.isUpvoted
                                ? AppColors.primary
                                : AppColors.neutral500,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            comment.upvotesCount > 0 ? '${comment.upvotesCount}' : 'J\'aime',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: comment.isUpvoted ? FontWeight.bold : FontWeight.w500,
                              color: comment.isUpvoted
                                  ? AppColors.primary
                                  : AppColors.neutral600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Pouce Bas
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      if (!isAuth) {
                        MemberActionSheet.show(context, featureTitle: 'Ne pas aimer un commentaire');
                        return;
                      }
                      onVote(-1);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            comment.isDownvoted
                                ? Icons.thumb_down_rounded
                                : Icons.thumb_down_outlined,
                            size: 15,
                            color: comment.isDownvoted
                                ? AppColors.error
                                : AppColors.neutral500,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            comment.downvotesCount > 0 ? '${comment.downvotesCount}' : 'J\'aime pas',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: comment.isDownvoted ? FontWeight.bold : FontWeight.w500,
                              color: comment.isDownvoted
                                  ? AppColors.error
                                  : AppColors.neutral600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
