import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/app_notification.dart';
import '../../../../shared/models/user_profile.dart';

/// Notifications de démonstration pour le mode déconnecté
final List<AppNotification> sampleNotifications = [
  AppNotification(
    id: 'notif-1',
    userId: 'current-user',
    senderId: 'user-demo-1',
    type: NotificationType.like,
    title: 'Nouveau J\'aime',
    body: 'Samuel E. a aimé votre publication "Coucher de soleil à Kribi"',
    isRead: false,
    createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
    senderProfile: UserProfile(
      id: 'user-demo-1',
      username: 'samuel_etoo',
      displayName: 'Samuel E.',
      city: 'Douala',
      country: 'CM',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&q=80',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      updatedAt: DateTime.now(),
    ),
  ),
  AppNotification(
    id: 'notif-2',
    userId: 'current-user',
    senderId: 'user-demo-2',
    type: NotificationType.comment,
    title: 'Nouveau commentaire',
    body: 'Carine Ngo a commenté : "Magnifique photo ! C\'est quel coin exactement ?"',
    isRead: false,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    senderProfile: UserProfile(
      id: 'user-demo-2',
      username: 'carine_mobi',
      displayName: 'Carine Ngo',
      city: 'Yaoundé',
      country: 'CM',
      avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&q=80',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      updatedAt: DateTime.now(),
    ),
  ),
  AppNotification(
    id: 'notif-3',
    userId: 'current-user',
    type: NotificationType.system,
    title: 'Bienvenue sur MOBI ! 🇨🇲',
    body: 'Découvrez les meilleurs restaurants, plages et loisirs du Cameroun.',
    isRead: true,
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
  ),
];

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  SupabaseClient? get _clientSafe {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  /// Récupère la liste des notifications réelles de l'utilisateur
  Future<List<AppNotification>> getNotifications({int limit = 30}) async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) return [];

    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('notifications')
          .select('*')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 6));

      final list = (response as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (list.isEmpty) return [];

      // Enrichir avec les profils des expéditeurs sans jointure PostgREST directe
      final senderIds = list
          .map((n) => n['sender_id'] as String?)
          .whereType<String>()
          .toSet()
          .toList();

      final profilesMap = <String, Map<String, dynamic>>{};
      if (senderIds.isNotEmpty) {
        try {
          final profRes = await client
              .from('profiles')
              .select('*')
              .inFilter('id', senderIds)
              .timeout(const Duration(seconds: 3));
          for (final p in profRes as List<dynamic>) {
            final map = Map<String, dynamic>.from(p as Map);
            profilesMap[map['id'] as String] = map;
          }
        } catch (_) {}
      }

      return list.map((json) {
        final sid = json['sender_id'] as String?;
        if (sid != null && profilesMap.containsKey(sid)) {
          json['profiles'] = profilesMap[sid];
        }
        return AppNotification.fromJson(json);
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Récupère le nombre de notifications non lues
  Future<int> getUnreadCount() async {
    final client = _clientSafe;
    if (client == null || !AppConfig.isConfigured) return 0;

    final user = client.auth.currentUser;
    if (user == null) return 0;

    try {
      final response = await client
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false)
          .timeout(const Duration(seconds: 4));

      return (response as List<dynamic>).length;
    } catch (_) {
      return 0;
    }
  }

  /// Marque une notification comme lue
  Future<void> markAsRead(String notificationId) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);
    } catch (_) {}
  }

  /// Marque toutes les notifications comme lues
  Future<void> markAllAsRead() async {
    if (!AppConfig.isConfigured) return;

    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      await _client
          .from('notifications')
          .update({'is_read': true})
          .eq('user_id', user.id)
          .eq('is_read', false);
    } catch (_) {}
  }
}
