import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/app_notification.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/services/notification_service.dart';

class NotificationsState {
  final List<AppNotification> notifications;
  final bool isLoading;
  final int unreadCount;
  final String? error;

  const NotificationsState({
    this.notifications = const [],
    this.isLoading = false,
    this.unreadCount = 0,
    this.error,
  });

  NotificationsState copyWith({
    List<AppNotification>? notifications,
    bool? isLoading,
    int? unreadCount,
    String? error,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      isLoading:     isLoading ?? this.isLoading,
      unreadCount:   unreadCount ?? this.unreadCount,
      error:         error,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier() : super(const NotificationsState()) {
    loadNotifications();
  }

  final NotificationService _service = NotificationService.instance;

  Future<void> loadNotifications() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getNotifications();
      final count = await _service.getUnreadCount();
      state = state.copyWith(
        notifications: list,
        unreadCount: count,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger vos notifications.',
      );
    }
  }

  Future<void> markAsRead(String id) async {
    await _service.markAsRead(id);
    final updated = state.notifications.map((n) {
      if (n.id == id) return n.copyWith(isRead: true);
      return n;
    }).toList();

    final newCount = updated.where((n) => !n.isRead).length;
    state = state.copyWith(notifications: updated, unreadCount: newCount);
  }

  Future<void> markAllAsRead() async {
    await _service.markAllAsRead();
    final updated = state.notifications.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(notifications: updated, unreadCount: 0);
  }

  Future<void> refresh() => loadNotifications();
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  // Recharger automatiquement quand l'état d'authentification change
  ref.watch(authStatusProvider);
  return NotificationsNotifier();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).unreadCount;
});
