import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../providers/chat_notifier.dart';

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.conversations.isEmpty
              ? RefreshIndicator(
                  onRefresh: ref.read(conversationsProvider.notifier).refresh,
                  child: ListView(
                    children: const [
                      SizedBox(height: 100),
                      MobiEmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Aucune discussion',
                        subtitle: 'Discutez en direct avec d\'autres membres en visitant leur profil ou leurs publications.',
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: ref.read(conversationsProvider.notifier).refresh,
                  child: ListView.separated(
                    itemCount: state.conversations.length,
                    separatorBuilder: (_, __) => Divider(
                      indent: 76,
                      height: 1,
                      color: isDark ? AppColors.borderDark : AppColors.border,
                    ),
                    itemBuilder: (context, index) {
                      final conv = state.conversations[index];
                      final other = conv.otherParticipant;

                      return ListTile(
                        onTap: () {
                          context.push(RouteNames.chatPath(conv.id));
                        },
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primarySurface,
                          backgroundImage: other.avatarUrl != null
                              ? CachedNetworkImageProvider(other.avatarUrl!)
                              : null,
                          child: other.avatarUrl == null
                              ? Text(
                                  other.displayName.isNotEmpty
                                      ? other.displayName[0].toUpperCase()
                                      : 'M',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                    fontFamily: 'Poppins',
                                  ),
                                )
                              : null,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                other.displayName,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFamily: 'Poppins',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              timeago.format(conv.lastMessageAt, locale: 'fr'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: conv.unreadCount > 0 ? AppColors.primary : AppColors.textHint,
                                fontSize: 11,
                                fontWeight: conv.unreadCount > 0 ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Row(
                          children: [
                            Expanded(
                              child: Text(
                                conv.lastMessage ?? 'Nouvelle discussion',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: conv.unreadCount > 0
                                      ? (isDark ? Colors.white : AppColors.textPrimary)
                                      : AppColors.textSecondary,
                                  fontWeight: conv.unreadCount > 0 ? FontWeight.w600 : FontWeight.w400,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (conv.unreadCount > 0)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${conv.unreadCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
