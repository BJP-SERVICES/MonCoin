import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../shared/models/content_report.dart';
import '../../../../shared/models/post.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/admin_notifier.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _userSearchCtrl = TextEditingController();
  final TextEditingController _postSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userSearchCtrl.dispose();
    _postSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentProfile = ref.watch(currentProfileProvider);
    final isSuperAdmin = currentProfile?.isSuperAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.security_rounded, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            const Text(
              'Modération & Admin',
              style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSuperAdmin ? AppColors.accent : AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isSuperAdmin ? 'SUPER ADMIN' : 'MODÉRATEUR',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_rounded), text: 'Vue d\'ensemble'),
            Tab(icon: Icon(Icons.report_problem_rounded), text: 'Signalements'),
            Tab(icon: Icon(Icons.article_rounded), text: 'Publications'),
            Tab(icon: Icon(Icons.people_alt_rounded), text: 'Membres'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _OverviewTab(onNavigateToTab: (index) => _tabController.animateTo(index)),
          const _ReportsTab(),
          _PostsTab(controller: _postSearchCtrl),
          _UsersTab(controller: _userSearchCtrl, isSuperAdmin: isSuperAdmin),
        ],
      ),
    );
  }
}

// ============================================================
// 1. ONGLET VUE D'ENSEMBLE
// ============================================================
class _OverviewTab extends ConsumerWidget {
  final void Function(int) onNavigateToTab;
  const _OverviewTab({required this.onNavigateToTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminStatsProvider);
        ref.read(adminReportsProvider.notifier).loadReports();
      },
      child: ListView(
        padding: const EdgeInsets.all(AppDimensions.paddingPageH),
        children: [
          const Text(
            'Statistiques de la communauté MOBI',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
          ),
          const SizedBox(height: 12),

          statsAsync.when(
            data: (stats) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _StatCard(
                  title: 'Signalements en attente',
                  count: '${stats.pendingReportsCount}',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.error,
                  onTap: () => onNavigateToTab(1),
                ),
                _StatCard(
                  title: 'Membres inscrits',
                  count: '${stats.usersCount}',
                  icon: Icons.people_outline_rounded,
                  color: AppColors.primary,
                  onTap: () => onNavigateToTab(3),
                ),
                _StatCard(
                  title: 'Publications partagées',
                  count: '${stats.postsCount}',
                  icon: Icons.photo_library_outlined,
                  color: AppColors.secondary,
                  onTap: () => onNavigateToTab(2),
                ),
                _StatCard(
                  title: 'Lieux enregistrés',
                  count: '${stats.placesCount}',
                  icon: Icons.place_outlined,
                  color: AppColors.accent,
                ),
              ],
            ),
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (_, __) => const Text('Impossible de charger les statistiques.'),
          ),

          const SizedBox(height: 24),
          const Text(
            'Règles et directives de modération',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              side: const BorderSide(color: AppColors.border),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GuidelineItem(
                    title: 'Tolérance zéro arnaques & faux prix',
                    desc: 'Tout post annonçant des tarifs frauduleux doit être masqué immédiatement.',
                  ),
                  Divider(height: 16),
                  _GuidelineItem(
                    title: 'Respect de la communauté',
                    desc: 'Les commentaires insultants ou haineux mènent à la suspension du compte.',
                  ),
                  Divider(height: 16),
                  _GuidelineItem(
                    title: 'Authenticité des lieux',
                    desc: 'Vérifiez la localisation GPS et l\'existence physique de chaque lieu signalé.',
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

class _StatCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Text(
                  count,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: color,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary.withValues(alpha: 0.8),
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidelineItem extends StatelessWidget {
  final String title;
  final String desc;
  const _GuidelineItem({required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'Poppins'),
        ),
        const SizedBox(height: 2),
        Text(desc, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}

// ============================================================
// 2. ONGLET SIGNALEMENTS
// ============================================================
class _ReportsTab extends ConsumerWidget {
  const _ReportsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminReportsProvider);

    return Column(
      children: [
        // Filtres par statut
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Tous'),
                selected: state.filterStatus == null,
                onSelected: (_) => ref.read(adminReportsProvider.notifier).filterByStatus(null),
              ),
              const SizedBox(width: 8),
              ...ReportStatus.values.map(
                (status) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(status.label),
                    selected: state.filterStatus == status,
                    onSelected: (_) => ref.read(adminReportsProvider.notifier).filterByStatus(status),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Liste
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.reports.isEmpty
                  ? const MobiEmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Aucun signalement',
                      subtitle: 'Tous les signalements pour ce filtre ont été traités.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(adminReportsProvider.notifier).loadReports(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: state.reports.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, index) {
                          final report = state.reports[index];
                          return _ReportCard(report: report);
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _ReportCard extends ConsumerWidget {
  final ContentReport report;
  const _ReportCard({required this.report});

  void _showResolveDialog(BuildContext context, WidgetRef ref) {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Traiter le signalement', style: TextStyle(fontFamily: 'Poppins')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Motif : ${report.reason.label}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Note de modération',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminReportsProvider.notifier).resolveReport(
                reportId: report.id,
                status: ReportStatus.dismissed,
                actionTaken: 'none',
                moderatorNotes: notesCtrl.text,
              );
            },
            child: const Text('Classer sans suite'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminReportsProvider.notifier).resolveReport(
                reportId: report.id,
                status: ReportStatus.resolved,
                actionTaken: 'hidden',
                moderatorNotes: notesCtrl.text,
              );
            },
            child: const Text('Masquer le contenu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeStr = timeago.format(report.createdAt, locale: 'fr');
    final isPending = report.status == ReportStatus.pending;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        side: BorderSide(
          color: isPending ? AppColors.error.withValues(alpha: 0.5) : AppColors.border,
          width: isPending ? 1.5 : 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    report.reason.label,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  timeStr,
                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Cible : ${report.targetType.label} (ID: ${report.targetId})',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            if (report.details != null && report.details!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '« ${report.details!} »',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textPrimary.withValues(alpha: 0.85),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Statut : ${report.status.label}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isPending ? AppColors.error : AppColors.primary,
                  ),
                ),
                if (isPending)
                  TextButton.icon(
                    icon: const Icon(Icons.gavel_rounded, size: 16),
                    label: const Text('Traiter'),
                    onPressed: () => _showResolveDialog(context, ref),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 3. ONGLET PUBLICATIONS
// ============================================================
class _PostsTab extends ConsumerWidget {
  final TextEditingController controller;
  const _PostsTab({required this.controller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminPostsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Rechercher une publication...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear_rounded),
                onPressed: () {
                  controller.clear();
                  ref.read(adminPostsProvider.notifier).search('');
                },
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onSubmitted: (val) => ref.read(adminPostsProvider.notifier).search(val),
          ),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.posts.isEmpty
                  ? const MobiEmptyState(
                      icon: Icons.article_outlined,
                      title: 'Aucune publication',
                      subtitle: 'Lancez une recherche ou rafraîchissez la liste.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(adminPostsProvider.notifier).loadPosts(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: state.posts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, index) {
                          final post = state.posts[index];
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              leading: Icon(
                                post.isPublished ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                color: post.isPublished ? AppColors.primary : AppColors.error,
                              ),
                              title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${post.placeName} • ${post.city}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Switch(
                                    value: post.isPublished,
                                    activeTrackColor: AppColors.primary,
                                    onChanged: (_) {
                                      ref.read(adminPostsProvider.notifier).togglePostVisibility(
                                            post.id,
                                            post.isPublished,
                                          );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                    tooltip: 'Supprimer définitivement',
                                    onPressed: () => _confirmDeletePost(ctx, ref, post),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  void _confirmDeletePost(BuildContext context, WidgetRef ref, Post post) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette publication ?'),
        content: Text(
          'Voulez-vous supprimer définitivement "${post.title}" ?\n\nCette action est irréversible et supprimera le post, ses photos et ses commentaires.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(adminPostsProvider.notifier).deletePost(post.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Publication supprimée.')),
                );
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 4. ONGLET UTILISATEURS
// ============================================================
class _UsersTab extends ConsumerWidget {
  final TextEditingController controller;
  final bool isSuperAdmin;

  const _UsersTab({required this.controller, required this.isSuperAdmin});

  void _showRoleDialog(BuildContext context, WidgetRef ref, UserProfile user) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Modifier le rôle de ${user.displayName}'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminUsersProvider.notifier).updateUserRole(user.id, 'member');
            },
            child: const Text('Membre standard'),
          ),
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminUsersProvider.notifier).updateUserRole(user.id, 'moderator');
            },
            child: const Text('Modérateur MOBI 🛡️'),
          ),
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminUsersProvider.notifier).updateUserRole(user.id, 'super_admin');
            },
            child: const Text('Super Administrateur 👑'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminUsersProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou @pseudo...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear_rounded),
                onPressed: () {
                  controller.clear();
                  ref.read(adminUsersProvider.notifier).search('');
                },
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onSubmitted: (val) => ref.read(adminUsersProvider.notifier).search(val),
          ),
        ),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.users.isEmpty
                  ? const MobiEmptyState(
                      icon: Icons.person_search_rounded,
                      title: 'Aucun membre trouvé',
                      subtitle: 'Essayez un autre mot-clé.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.read(adminUsersProvider.notifier).loadUsers(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: state.users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, index) {
                          final user = state.users[index];
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primarySurface,
                                child: Text(
                                  user.displayName.isNotEmpty ? user.displayName[0] : 'U',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      user.displayName,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: user.isSuperAdmin
                                          ? AppColors.accent
                                          : (user.isModerator ? AppColors.primary : AppColors.surfaceVariant),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      user.role.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: user.isModerator ? Colors.white : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text('@${user.username} • ${user.city}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSuperAdmin)
                                    IconButton(
                                      icon: const Icon(Icons.manage_accounts_rounded, size: 20),
                                      tooltip: 'Changer le rôle',
                                      onPressed: () => _showRoleDialog(context, ref, user),
                                    ),
                                  IconButton(
                                    icon: Icon(
                                      user.isActive ? Icons.block_rounded : Icons.check_circle_rounded,
                                      color: user.isActive ? AppColors.error : AppColors.primary,
                                      size: 20,
                                    ),
                                    tooltip: user.isActive ? 'Suspendre' : 'Réactiver',
                                    onPressed: () {
                                      ref.read(adminUsersProvider.notifier).toggleUserStatus(
                                            user.id,
                                            user.isActive,
                                          );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
