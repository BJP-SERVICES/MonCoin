import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/admin_stats.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/user_profile.dart';
import '../../data/services/admin_service.dart';

// Provider du service
final adminServiceProvider = Provider<AdminService>((ref) => AdminService.instance);

// Provider des statistiques
final adminStatsProvider = FutureProvider<AdminStats>((ref) async {
  return ref.watch(adminServiceProvider).getAdminStats();
});

// État des signalements
class AdminReportsState {
  final List<ContentReport> reports;
  final ReportStatus? filterStatus;
  final bool isLoading;
  final String? error;

  const AdminReportsState({
    this.reports = const [],
    this.filterStatus,
    this.isLoading = false,
    this.error,
  });

  AdminReportsState copyWith({
    List<ContentReport>? reports,
    ReportStatus? filterStatus,
    bool clearFilter = false,
    bool? isLoading,
    String? error,
  }) {
    return AdminReportsState(
      reports: reports ?? this.reports,
      filterStatus: clearFilter ? null : (filterStatus ?? this.filterStatus),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AdminReportsNotifier extends StateNotifier<AdminReportsState> {
  AdminReportsNotifier(this._service) : super(const AdminReportsState()) {
    loadReports();
  }

  final AdminService _service;

  Future<void> loadReports() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getReports(status: state.filterStatus);
      state = state.copyWith(reports: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur lors du chargement des signalements.');
    }
  }

  void filterByStatus(ReportStatus? status) {
    if (status == null) {
      state = state.copyWith(clearFilter: true);
    } else {
      state = state.copyWith(filterStatus: status);
    }
    loadReports();
  }

  Future<void> resolveReport({
    required String reportId,
    required ReportStatus status,
    required String actionTaken,
    String? moderatorNotes,
  }) async {
    try {
      await _service.resolveReport(
        reportId: reportId,
        status: status,
        actionTaken: actionTaken,
        moderatorNotes: moderatorNotes,
      );
      // Mettre à jour localement
      final updated = state.reports.map((r) {
        if (r.id == reportId) {
          return r.copyWith(
            status: status,
            actionTaken: actionTaken,
            moderatorNotes: moderatorNotes,
            resolvedAt: DateTime.now(),
          );
        }
        return r;
      }).toList();
      state = state.copyWith(reports: updated);
    } catch (e) {
      state = state.copyWith(error: 'Erreur lors de la mise à jour du signalement.');
    }
  }
}

final adminReportsProvider = StateNotifierProvider<AdminReportsNotifier, AdminReportsState>((ref) {
  return AdminReportsNotifier(ref.watch(adminServiceProvider));
});

// État des utilisateurs
class AdminUsersState {
  final List<UserProfile> users;
  final String searchQuery;
  final bool isLoading;
  final String? error;

  const AdminUsersState({
    this.users = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });

  AdminUsersState copyWith({
    List<UserProfile>? users,
    String? searchQuery,
    bool? isLoading,
    String? error,
  }) {
    return AdminUsersState(
      users: users ?? this.users,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AdminUsersNotifier extends StateNotifier<AdminUsersState> {
  AdminUsersNotifier(this._service) : super(const AdminUsersState()) {
    loadUsers();
  }

  final AdminService _service;

  Future<void> loadUsers() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getAllUsers(searchQuery: state.searchQuery);
      state = state.copyWith(users: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur lors du chargement des membres.');
    }
  }

  void search(String query) {
    state = state.copyWith(searchQuery: query);
    loadUsers();
  }

  Future<void> toggleUserStatus(String userId, bool currentStatus) async {
    final newStatus = !currentStatus;
    try {
      await _service.toggleUserStatus(userId: userId, isActive: newStatus);
      final updated = state.users.map((u) {
        if (u.id == userId) return u.copyWith(isActive: newStatus);
        return u;
      }).toList();
      state = state.copyWith(users: updated);
    } catch (e) {
      state = state.copyWith(error: 'Erreur lors du changement de statut du compte.');
    }
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    try {
      await _service.updateUserRole(userId: userId, newRole: newRole);
      final updated = state.users.map((u) {
        if (u.id == userId) return u.copyWith(role: newRole);
        return u;
      }).toList();
      state = state.copyWith(users: updated);
    } catch (e) {
      state = state.copyWith(error: 'Erreur lors de la modification du rôle.');
    }
  }
}

final adminUsersProvider = StateNotifierProvider<AdminUsersNotifier, AdminUsersState>((ref) {
  return AdminUsersNotifier(ref.watch(adminServiceProvider));
});

// État des publications
class AdminPostsState {
  final List<Post> posts;
  final String searchQuery;
  final bool isLoading;
  final String? error;

  const AdminPostsState({
    this.posts = const [],
    this.searchQuery = '',
    this.isLoading = false,
    this.error,
  });

  AdminPostsState copyWith({
    List<Post>? posts,
    String? searchQuery,
    bool? isLoading,
    String? error,
  }) {
    return AdminPostsState(
      posts: posts ?? this.posts,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AdminPostsNotifier extends StateNotifier<AdminPostsState> {
  AdminPostsNotifier(this._service) : super(const AdminPostsState()) {
    loadPosts();
  }

  final AdminService _service;

  Future<void> loadPosts() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final list = await _service.getAllPosts(searchQuery: state.searchQuery);
      state = state.copyWith(posts: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Erreur lors du chargement des publications.');
    }
  }

  void search(String query) {
    state = state.copyWith(searchQuery: query);
    loadPosts();
  }

  Future<void> togglePostVisibility(String postId, bool currentVisibility) async {
    final newVisibility = !currentVisibility;
    try {
      await _service.togglePostVisibility(postId: postId, isPublished: newVisibility);
      final updated = state.posts.map((p) {
        if (p.id == postId) return p.copyWith(isPublished: newVisibility);
        return p;
      }).toList();
      state = state.copyWith(posts: updated);
    } catch (e) {
      state = state.copyWith(error: 'Erreur lors du changement de visibilité.');
    }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _service.deletePost(postId);
      final updated = state.posts.where((p) => p.id != postId).toList();
      state = state.copyWith(posts: updated);
    } catch (e) {
      state = state.copyWith(error: 'Erreur lors de la suppression de la publication.');
    }
  }
}

final adminPostsProvider = StateNotifierProvider<AdminPostsNotifier, AdminPostsState>((ref) {
  return AdminPostsNotifier(ref.watch(adminServiceProvider));
});
