import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../shared/models/app_notification.dart';
import '../providers/notification_notifier.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
        ),
        elevation: 0,
        actions: [
          if (state.notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () {
                ref.read(notificationsProvider.notifier).markAllAsRead();
              },
              child: const Text('Tout marquer lu'),
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.notifications.isEmpty
              ? RefreshIndicator(
                  onRefresh: ref.read(notificationsProvider.notifier).refresh,
                  child: ListView(
                    children: const [
                      SizedBox(height: 100),
                      MobiEmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'Aucune notification',
                        subtitle: 'Vous serez notifié dès qu\'un membre aimera ou commentera vos publications.',
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: ref.read(notificationsProvider.notifier).refresh,
                  child: ListView.separated(
                    itemCount: state.notifications.length,
                    separatorBuilder: (_, __) => Divider(
                      indent: 72,
                      height: 1,
                      color: isDark ? AppColors.borderDark : AppColors.border,
                    ),
                    itemBuilder: (context, index) {
                      final notif = state.notifications[index];

                      return ListTile(
                        tileColor: notif.isRead
                            ? null
                            : (isDark
                                ? AppColors.primary.withValues(alpha: 0.08)
                                : AppColors.primarySurface.withValues(alpha: 0.5)),
                        onTap: () {
                          if (!notif.isRead) {
                            ref.read(notificationsProvider.notifier).markAsRead(notif.id);
                          }

                          // Redirection intelligente selon le type
                          if (notif.type == NotificationType.message &&
                              notif.data['conversation_id'] != null) {
                            context.push(RouteNames.chatPath(notif.data['conversation_id'] as String));
                          } else if (notif.data['post_id'] != null) {
                            context.go(RouteNames.home);
                          } else if (notif.type == NotificationType.follow) {
                            context.go(RouteNames.profile);
                          }
                        },
                        leading: _buildNotificationIcon(notif.type),
                        title: Text(
                          notif.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              notif.body,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark ? Colors.white70 : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeago.format(notif.createdAt, locale: 'fr'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textHint,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        trailing: notif.isRead
                            ? null
                            : Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildNotificationIcon(NotificationType type) {
    IconData icon;
    Color color;

    switch (type) {
      case NotificationType.like:
        icon = Icons.favorite_rounded;
        color = AppColors.like;
      case NotificationType.comment:
        icon = Icons.chat_bubble_rounded;
        color = AppColors.comment;
      case NotificationType.message:
        icon = Icons.mail_rounded;
        color = AppColors.primary;
      case NotificationType.follow:
        icon = Icons.person_add_rounded;
        color = AppColors.secondary;
      case NotificationType.rating:
        icon = Icons.star_rounded;
        color = AppColors.accent;
      case NotificationType.system:
        icon = Icons.info_rounded;
        color = AppColors.accent;
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}
