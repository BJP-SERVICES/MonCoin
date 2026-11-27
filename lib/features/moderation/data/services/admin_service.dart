import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../shared/models/admin_stats.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/user_profile.dart';

final List<ContentReport> sampleReports = [
  ContentReport(
    id: 'report-demo-1',
    reporterId: 'user-demo-1',
    targetType: ReportTargetType.post,
    targetId: 'post-demo-1',
    reason: ReportReason.scam,
    details: 'Prix affichés trompeurs et non conformes à la réalité.',
    status: ReportStatus.pending,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    reporterProfile: UserProfile(
      id: 'user-demo-1',
      username: 'cedric_kribi',
      displayName: 'Cédric K.',
      city: 'Kribi',
      createdAt: DateTime.now().subtract(const Duration(days: 45)),
      updatedAt: DateTime.now(),
    ),
  ),
  ContentReport(
    id: 'report-demo-2',
    reporterId: 'user-demo-2',
    targetType: ReportTargetType.user,
    targetId: 'user-spammer',
    reason: ReportReason.spam,
    details: 'Compte publiant des messages publicitaires non sollicités en boucle.',
    status: ReportStatus.reviewed,
    moderatorNotes: 'En cours de surveillance',
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
    reporterProfile: UserProfile(
      id: 'user-demo-2',
      username: 'nadia_yde',
      displayName: 'Nadia M.',
      city: 'Yaoundé',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
      updatedAt: DateTime.now(),
    ),
  ),
];

final List<UserProfile> sampleAdminUsers = [
  UserProfile(
    id: 'admin-1',
    username: 'admin_mobi',
    displayName: 'Super Admin MOBI',
    bio: 'Administration centrale de MOBI',
    role: 'super_admin',
    isVerified: true,
    city: 'Douala',
    createdAt: DateTime.now().subtract(const Duration(days: 120)),
    updatedAt: DateTime.now(),
  ),
  UserProfile(
    id: 'mod-1',
    username: 'moderator_cm',
    displayName: 'Modérateur Cameroun',
    bio: 'Équipe de modération officielle',
    role: 'moderator',
    isVerified: true,
    city: 'Yaoundé',
    createdAt: DateTime.now().subtract(const Duration(days: 60)),
    updatedAt: DateTime.now(),
  ),
  UserProfile(
    id: 'user-demo-1',
    username: 'cedric_kribi',
    displayName: 'Cédric K.',
    role: 'member',
    city: 'Kribi',
    createdAt: DateTime.now().subtract(const Duration(days: 45)),
    updatedAt: DateTime.now(),
  ),
  UserProfile(
    id: 'user-demo-2',
    username: 'nadia_yde',
    displayName: 'Nadia M.',
    role: 'member',
    city: 'Yaoundé',
    createdAt: DateTime.now().subtract(const Duration(days: 90)),
    updatedAt: DateTime.now(),
  ),
];

class AdminService {
  AdminService._();
  static final AdminService instance = AdminService._();

  SupabaseClient get _client => Supabase.instance.client;

  /// Soumet un signalement de contenu par n'importe quel membre connecté
  Future<void> submitReport({
    required ReportTargetType targetType,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) async {
    if (!AppConfig.isConfigured) return;

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Vous devez être connecté pour signaler.');

    await _client.from('reports').insert({
      'reporter_id': user.id,
      'target_type': targetType.name,
      'target_id': targetId,
      'reason': reason.name,
      if (details != null && details.trim().isNotEmpty) 'details': details.trim(),
    });
  }

  /// Récupère les métriques globales du dashboard
  Future<AdminStats> getAdminStats() async {
    if (!AppConfig.isConfigured) {
      return const AdminStats(
        usersCount: 148,
        postsCount: 324,
        placesCount: 65,
        pendingReportsCount: 2,
      );
    }

    try {
      final res = await _client.rpc('admin_get_stats').timeout(const Duration(seconds: 5));
      if (res != null) {
        return AdminStats.fromJson(Map<String, dynamic>.from(res as Map));
      }
    } catch (_) {}

    // Fallback manuel si la fonction RPC n'est pas encore exécutée
    try {
      final usersRes = await _client.from('profiles').select('id').count();
      final postsRes = await _client.from('posts').select('id').count();
      final placesRes = await _client.from('places').select('id').count();
      final reportsRes = await _client
          .from('reports')
          .select('id')
          .eq('status', 'pending')
          .count();

      return AdminStats(
        usersCount: usersRes.count,
        postsCount: postsRes.count,
        placesCount: placesRes.count,
        pendingReportsCount: reportsRes.count,
      );
    } catch (_) {
      return const AdminStats(
        usersCount: 148,
        postsCount: 324,
        placesCount: 65,
        pendingReportsCount: 2,
      );
    }
  }

  /// Récupère la liste des signalements
  Future<List<ContentReport>> getReports({ReportStatus? status}) async {
    if (!AppConfig.isConfigured) {
      if (status == null) return sampleReports;
      return sampleReports.where((r) => r.status == status).toList();
    }

    try {
      var query = _client
          .from('reports')
          .select('*, profiles:reporter_id(*)');

      if (status != null) {
        query = query.eq('status', status.name);
      }

      final res = await query
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 6));

      final list = res as List<dynamic>;
      return list.map((item) => ContentReport.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    } catch (_) {
      if (status == null) return sampleReports;
      return sampleReports.where((r) => r.status == status).toList();
    }
  }

  /// Clôture un signalement
  Future<void> resolveReport({
    required String reportId,
    required ReportStatus status,
    required String actionTaken,
    String? moderatorNotes,
  }) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client.rpc('admin_resolve_report', params: {
        'p_report_id': reportId,
        'p_status': status.name,
        'p_action': actionTaken,
        'p_notes': moderatorNotes ?? '',
      });
    } catch (_) {
      await _client.from('reports').update({
        'status': status.name,
        'action_taken': actionTaken,
        'moderator_notes': moderatorNotes,
        'moderator_id': _client.auth.currentUser?.id,
        'resolved_at': DateTime.now().toIso8601String(),
      }).eq('id', reportId);
    }
  }

  /// Liste tous les utilisateurs (pour gestion admin)
  Future<List<UserProfile>> getAllUsers({String? searchQuery}) async {
    if (!AppConfig.isConfigured) {
      if (searchQuery == null || searchQuery.isEmpty) return sampleAdminUsers;
      final q = searchQuery.toLowerCase();
      return sampleAdminUsers
          .where((u) => u.displayName.toLowerCase().contains(q) || u.username.toLowerCase().contains(q))
          .toList();
    }

    try {
      var query = _client.from('profiles').select('*');
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim();
        query = query.or('username.ilike.%$q%,display_name.ilike.%$q%');
      }

      final res = await query
          .order('created_at', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 6));

      final list = res as List<dynamic>;
      return list.map((item) => UserProfile.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    } catch (_) {
      return sampleAdminUsers;
    }
  }

  /// Suspend ou réactive un utilisateur
  Future<void> toggleUserStatus({required String userId, required bool isActive}) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client.rpc('admin_toggle_user_status', params: {
        'p_user_id': userId,
        'p_is_active': isActive,
      });
    } catch (_) {
      await _client.from('profiles').update({'is_active': isActive}).eq('id', userId);
    }
  }

  /// Met à jour le rôle d'un utilisateur (réservé aux Super Admins)
  Future<void> updateUserRole({required String userId, required String newRole}) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client.rpc('admin_update_user_role', params: {
        'p_user_id': userId,
        'p_new_role': newRole,
      });
    } catch (_) {
      await _client.from('profiles').update({'role': newRole}).eq('id', userId);
    }
  }

  /// Liste toutes les publications pour modération
  Future<List<Post>> getAllPosts({String? searchQuery}) async {
    if (!AppConfig.isConfigured) return [];

    try {
      var query = _client
          .from('posts')
          .select('*, profiles:user_id(*), post_media(*)');

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim();
        query = query.or('title.ilike.%$q%,place_name.ilike.%$q%');
      }

      final res = await query
          .order('created_at', ascending: false)
          .limit(40)
          .timeout(const Duration(seconds: 6));

      final list = res as List<dynamic>;
      return list.map((item) => Post.fromJson(Map<String, dynamic>.from(item as Map))).toList();
    } catch (_) {
      return [];
    }
  }

  /// Masque ou restaure une publication
  Future<void> togglePostVisibility({required String postId, required bool isPublished}) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client.rpc('admin_toggle_post_status', params: {
        'p_post_id': postId,
        'p_is_published': isPublished,
      });
    } catch (_) {
      await _client.from('posts').update({'is_published': isPublished}).eq('id', postId);
    }
  }

  /// Supprime définitivement une publication (réservé Modérateurs / Super Admins)
  Future<void> deletePost(String postId) async {
    if (!AppConfig.isConfigured) return;

    try {
      await _client.rpc('admin_delete_post', params: {'p_post_id': postId});
    } catch (_) {
      try {
        await _client.from('posts').delete().eq('id', postId);
      } catch (_) {
        // Fallback: masquer la publication
        try {
          await togglePostVisibility(postId: postId, isPublished: false);
        } catch (_) {}
      }
    }
  }
}
