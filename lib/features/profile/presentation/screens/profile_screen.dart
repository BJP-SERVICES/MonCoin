import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../auth/data/services/profile_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../home/presentation/providers/feed_notifier.dart';
import '../../../publish/data/services/publish_service.dart';
import '../../data/services/follow_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authStatus = ref.watch(authStatusProvider);
    final profile    = ref.watch(currentProfileProvider);

    if (authStatus == MobiAuthStatus.loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if ((authStatus == MobiAuthStatus.authenticated ||
            authStatus == MobiAuthStatus.needsSetup) &&
        profile != null) {
      return _AuthenticatedProfileView(profile: profile);
    }

    // Sécurité : si une session Supabase existe malgré un profil null
    final supabaseUser = Supabase.instance.client.auth.currentUser;
    if (supabaseUser != null) {
      final meta = supabaseUser.userMetadata ?? {};
      final fullName = (meta['full_name'] ??
          meta['name'] ??
          supabaseUser.email?.split('@').first ??
          'Membre MOBI') as String;
      final avatar = (meta['avatar_url'] ?? meta['picture']) as String?;
      final cleanUid = supabaseUser.id.replaceAll('-', '');
      final shortUid = cleanUid.length >= 8 ? cleanUid.substring(0, 8) : cleanUid;
      final fallback = UserProfile(
        id: supabaseUser.id,
        username: 'user_$shortUid',
        displayName: fullName,
        avatarUrl: avatar,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      return _AuthenticatedProfileView(profile: fallback);
    }

    // Vue visiteur
    return _VisitorProfileView();
  }
}


// ============================================================
// Vue Visiteur
// ============================================================

class _VisitorProfileView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Paramètres & À propos',
            onPressed: () => context.push(RouteNames.settings),
          ),
        ],
      ),
      body: MobiEmptyState(
        icon: Icons.person_outline_rounded,
        title: 'Pas encore de compte\u00a0?',
        subtitle:
            'Créez un compte MOBI pour partager vos découvertes, '
            'commenter, aimer des publications et bien plus encore\u00a0!',
        actionLabel: 'Créer un compte',
        onAction: () => context.push(RouteNames.signUp),
      ),
    );
  }
}


// ============================================================
// Vue Authentifiée
// ============================================================

class _AuthenticatedProfileView extends ConsumerWidget {
  final UserProfile profile;
  const _AuthenticatedProfileView({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(authProvider.notifier).refreshProfile(),
        child: CustomScrollView(
        slivers: [
          // ── AppBar avec avatar ─────────────────────────────────
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      // Avatar avec bouton de modification photo
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            backgroundImage: profile.avatarUrl != null
                                ? NetworkImage(profile.avatarUrl!)
                                : null,
                            child: profile.avatarUrl == null
                                ? Text(
                                    profile.displayName.isNotEmpty
                                        ? profile.displayName[0].toUpperCase()
                                        : 'M',
                                    style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFamily: 'Poppins',
                                    ),
                                  )
                                : null,
                          ),
                          GestureDetector(
                            onTap: () => _pickAndUploadAvatar(context, ref, profile),
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
                tooltip: 'Paramètres & À propos',
                onPressed: () => context.push(RouteNames.settings),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                tooltip: 'Modifier le profil',
                onPressed: () => _showEditProfile(context, ref, profile),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                tooltip: 'Se déconnecter',
                onPressed: () => _confirmSignOut(context, ref),
              ),
            ],
          ),

          // ── Corps du profil ───────────────────────────────────
          SliverToBoxAdapter(
            child: ResponsiveCenter(
              maxWidth: 720,
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.paddingPageH),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom + username
                  Text(
                    profile.displayName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.alternate_email_rounded,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        profile.username,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary),
                      ),
                      if (profile.isVerified) ...[ 
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded,
                            size: 16, color: AppColors.primary),
                      ],
                    ],
                  ),

                  // Bio
                  if (profile.bio != null && profile.bio!.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.spacingM),
                    Text(profile.bio!,
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],

                  // Ville
                  if (profile.city.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.spacingS),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          profile.city,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: AppDimensions.spacingXl),

                  // Statistiques
                  _StatsRow(profile: profile),

                  // Bannière Espace Modérateur / Admin (Phase 8)
                  if (profile.isModerator) ...[
                    const SizedBox(height: AppDimensions.spacingL),
                    InkWell(
                      onTap: () => context.push(RouteNames.admin),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.security_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.isSuperAdmin
                                        ? 'Panneau Super Administrateur'
                                        : 'Espace Modération & Admin',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  Text(
                                    'Gérer les signalements, membres et publications',
                                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: AppDimensions.spacingXxl),
                  const Divider(),
                  const SizedBox(height: AppDimensions.spacingM),

                  // Publications réelles de l'utilisateur
                  Text(
                    'Mes publications',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                  _UserPostsGrid(userId: profile.id),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  // ── Confirmation de déconnexion ───────────────────────────────
  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter\u00a0?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).signOut();
            },
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );
  }

  // ── Bottom sheet de modification du profil ────────────────────
  void _showEditProfile(BuildContext context, WidgetRef ref, UserProfile profile) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _EditProfileSheet(profile: profile),
    );
  }

  // ── Choisir et téléverser une nouvelle photo de profil ───────
  Future<void> _pickAndUploadAvatar(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Choisir depuis la galerie', style: TextStyle(fontFamily: 'Poppins')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('Prendre une photo', style: TextStyle(fontFamily: 'Poppins')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (picked == null) return;

    try {
      if (context.mounted) {
        MobiSnackbar.success(context, 'Téléversement de la photo...');
      }

      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last.toLowerCase();
      final validExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';

      final publicUrl = await ProfileService.instance.uploadAvatar(
        userId: profile.id,
        fileBytes: bytes,
        fileExtension: validExt,
      );

      await ProfileService.instance.updateAvatarUrl(publicUrl);
      ref.read(authProvider.notifier).updateLocalProfile(
        profile.copyWith(avatarUrl: publicUrl),
      );

      if (context.mounted) {
        MobiSnackbar.success(context, 'Photo de profil mise à jour avec succès !');
      }
    } catch (e) {
      if (context.mounted) {
        MobiSnackbar.error(context, "Erreur lors de la mise à jour de la photo.");
      }
    }
  }
}


// ============================================================
// Statistiques du profil
// ============================================================

class _StatsRow extends StatelessWidget {
  final UserProfile profile;
  const _StatsRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _Stat(label: 'Publications', count: profile.postsCount),
        _Stat(
          label: 'Abonnés',
          count: profile.followersCount,
          onTap: () => _openFollowList(context, profile.id, isFollowers: true),
        ),
        _Stat(
          label: 'Abonnements',
          count: profile.followingCount,
          onTap: () => _openFollowList(context, profile.id, isFollowers: false),
        ),
      ],
    );
  }

  void _openFollowList(BuildContext context, String userId, {required bool isFollowers}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FollowListSheet(userId: userId, isFollowers: isFollowers),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int    count;
  final VoidCallback? onTap;
  const _Stat({required this.label, required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                const Icon(Icons.keyboard_arrow_down_rounded,
                    size: 14, color: AppColors.primary),
              ],
            ],
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: content,
    );
  }
}

// ============================================================
// Modale liste Abonnés / Abonnements avec recherche & désabonnement facile
// ============================================================

class _FollowListSheet extends ConsumerStatefulWidget {
  final String userId;
  final bool isFollowers;

  const _FollowListSheet({
    required this.userId,
    required this.isFollowers,
  });

  @override
  ConsumerState<_FollowListSheet> createState() => _FollowListSheetState();
}

class _FollowListSheetState extends ConsumerState<_FollowListSheet> {
  List<UserProfile> _users = [];
  bool _loading = true;
  String _search = '';
  final Set<String> _unfollowedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = widget.isFollowers
        ? await FollowService.instance.getFollowers(widget.userId)
        : await FollowService.instance.getFollowing(widget.userId);
    if (mounted) {
      setState(() {
        _users = list;
        _loading = false;
      });
    }
  }

  Future<void> _toggleUnfollow(UserProfile target) async {
    try {
      final nowFollowing = await FollowService.instance.toggleFollow(target.id);
      if (mounted) {
        setState(() {
          if (nowFollowing) {
            _unfollowedIds.remove(target.id);
          } else {
            _unfollowedIds.add(target.id);
          }
        });
        ref.read(authProvider.notifier).refreshProfile();
      }
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(context, 'Erreur : $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _users.where((u) {
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return u.displayName.toLowerCase().contains(q) ||
          u.username.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[350],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isFollowers ? 'Mes Abonnés (${_users.length})' : 'Mes Abonnements (${_users.length})',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins',
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Rechercher un membre...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Text(
                            widget.isFollowers
                                ? 'Aucun abonné pour le moment.'
                                : 'Vous ne suivez personne pour le moment.',
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final u = filtered[index];
                            final isUnfollowed = _unfollowedIds.contains(u.id);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primarySurface,
                                backgroundImage: u.avatarUrl != null
                                    ? NetworkImage(u.avatarUrl!)
                                    : null,
                                child: u.avatarUrl == null
                                    ? Text(
                                        u.displayName.isNotEmpty
                                            ? u.displayName[0].toUpperCase()
                                            : 'M',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : null,
                              ),
                              title: Text(
                                u.displayName,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              subtitle: Text(
                                '@${u.username}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              trailing: !widget.isFollowers
                                  ? OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: isUnfollowed
                                            ? AppColors.primary
                                            : AppColors.error,
                                        side: BorderSide(
                                          color: isUnfollowed
                                              ? AppColors.primary
                                              : AppColors.error.withValues(alpha: 0.6),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () => _toggleUnfollow(u),
                                      child: Text(
                                        isUnfollowed ? 'Suivre' : 'Se désabonner',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    )
                                  : null,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}


// ============================================================
// Grille des publications réelles de l'utilisateur
// ============================================================

class _UserPostsGrid extends ConsumerStatefulWidget {
  final String userId;
  const _UserPostsGrid({required this.userId});

  @override
  ConsumerState<_UserPostsGrid> createState() => _UserPostsGridState();
}

class _UserPostsGridState extends ConsumerState<_UserPostsGrid> {
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUserPosts();
  }

  Future<void> _loadUserPosts() async {
    try {
      final res = await Supabase.instance.client
          .from('posts')
          .select('id, title, place_name, likes_count, post_media(*)')
          .eq('user_id', widget.userId)
          .eq('is_published', true)
          .order('created_at', ascending: false)
          .limit(30)
          .timeout(const Duration(seconds: 4));

      if (mounted) {
        setState(() {
          _posts = (res as List<dynamic>)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _confirmDeletePost(BuildContext context, String postId, String title, {bool closeFullScreen = false}) {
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
          'Voulez-vous supprimer définitivement "$title" ?\n\nCette action est irréversible et supprimera le post, ses photos et ses commentaires.',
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
              if (closeFullScreen && Navigator.canPop(context)) {
                Navigator.pop(context);
              }
              await _deletePost(postId);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePost(String postId) async {
    try {
      await PublishService.instance.deletePost(postId, postAuthorId: widget.userId);
      if (mounted) {
        setState(() {
          _posts.removeWhere((p) => p['id'] == postId);
        });
      }
      ref.read(feedProvider.notifier).removePost(postId);
      ref.read(authProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Publication supprimée avec succès.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UserProfile?>(currentProfileProvider, (prev, next) {
      if (prev?.postsCount != next?.postsCount || prev?.id != next?.id) {
        _loadUserPosts();
      }
    });
    final currentProfile = ref.watch(currentProfileProvider);
    final isOwner = currentProfile?.id == widget.userId;
    final isAdmin = currentProfile != null &&
        (currentProfile.role == 'super_admin' || currentProfile.role == 'moderator' || currentProfile.role == 'admin');
    final canDelete = isOwner || isAdmin;

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_posts.isEmpty) {
      return MobiEmptyState(
        icon: Icons.photo_library_outlined,
        title: 'Aucune publication',
        subtitle: 'Partagez vos découvertes avec la communauté\u00a0!',
        actionLabel: 'Publier',
        onAction: () => context.go(RouteNames.publish),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _posts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final post = _posts[index];
        final mediaList = post['post_media'] as List<dynamic>? ?? [];
        final coverUrl = mediaList.isNotEmpty
            ? (mediaList.first['thumbnail_url'] ?? mediaList.first['url']) as String?
            : null;

        return GestureDetector(
          onTap: () {
            if (coverUrl != null) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (fullScreenCtx) => Scaffold(
                    backgroundColor: Colors.black,
                    appBar: AppBar(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      title: Text(
                        post['place_name'] ?? post['title'] ?? 'MOBI',
                        style: const TextStyle(fontSize: 16),
                      ),
                      actions: [
                        if (canDelete)
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                            tooltip: 'Supprimer la publication',
                            onPressed: () => _confirmDeletePost(
                              fullScreenCtx,
                              post['id'],
                              post['title'] ?? 'cette publication',
                              closeFullScreen: true,
                            ),
                          ),
                      ],
                    ),
                    body: Center(
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Image.network(coverUrl, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              );
            }
          },
          onLongPress: canDelete
              ? () {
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
                            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                            title: const Text(
                              'Supprimer la publication',
                              style: TextStyle(fontFamily: 'Poppins', color: AppColors.error, fontWeight: FontWeight.w600),
                            ),
                            onTap: () {
                              Navigator.pop(ctx);
                              _confirmDeletePost(context, post['id'], post['title'] ?? 'cette publication');
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }
              : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                coverUrl != null
                    ? Image.network(
                        coverUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.surfaceVariant,
                          child: const Icon(Icons.broken_image_rounded, size: 24),
                        ),
                      )
                    : Container(
                        color: AppColors.primarySurface,
                        child: Center(
                          child: Text(
                            post['place_name'] ?? 'MOBI',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                // Badge si vidéo
                if (mediaList.isNotEmpty && mediaList.first['media_type'] == 'video')
                  const Positioned(
                    top: 4,
                    right: 4,
                    child: Icon(Icons.videocam_rounded, color: Colors.white, size: 16),
                  ),
                Positioned(
                  bottom: 4,
                  left: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.favorite_rounded, color: Colors.white, size: 10),
                        const SizedBox(width: 2),
                        Text(
                          '${post['likes_count'] ?? 0}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


// ============================================================
// Feuille de modification du profil
// ============================================================

class _EditProfileSheet extends ConsumerStatefulWidget {
  final UserProfile profile;
  const _EditProfileSheet({required this.profile});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  String? _city;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl     = TextEditingController(text: widget.profile.displayName);
    _usernameCtrl = TextEditingController(text: widget.profile.username);
    _bioCtrl      = TextEditingController(text: widget.profile.bio ?? '');
    _city         = widget.profile.city.isEmpty ? null : widget.profile.city;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final newUsername = _usernameCtrl.text.trim();

    if (name.isEmpty) {
      MobiSnackbar.error(context, 'Le nom affiché est obligatoire.');
      return;
    }

    if (newUsername.length < 3 || !RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(newUsername)) {
      MobiSnackbar.error(context, "Le nom d'utilisateur doit contenir 3 à 30 caractères alphanumériques.");
      return;
    }

    setState(() => _loading = true);
    try {
      // Si le nom d'utilisateur a changé, vérifier la disponibilité
      if (newUsername.toLowerCase() != widget.profile.username.toLowerCase()) {
        final available = await ref.read(profileServiceProvider).isUsernameAvailable(newUsername);
        if (!available) {
          if (mounted) MobiSnackbar.error(context, "Ce nom d'utilisateur est déjà pris.");
          setState(() => _loading = false);
          return;
        }
      }

      final updated = widget.profile.copyWith(
        displayName: name,
        username:    newUsername,
        bio:         _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
        city:        _city ?? '',
      );

      final savedProfile =
          await ref.read(profileServiceProvider).updateProfile(updated);

      // Mise à jour de l'état du profil
      ref.read(authProvider.notifier).updateLocalProfile(savedProfile);

      // Propagation instantanée du nom et du pseudo dans toute l'application (Accueil & Explorer)
      ref.read(feedProvider.notifier).updateAuthorInfo(
        userId: savedProfile.id,
        displayName: savedProfile.displayName,
        username: savedProfile.username,
        avatarUrl: savedProfile.avatarUrl,
      );

      if (mounted) {
        Navigator.pop(context);
        MobiSnackbar.success(context, 'Profil mis à jour\u00a0!');
      }
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(context, 'Erreur lors de la mise à jour.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left:   AppDimensions.paddingPageH,
        right:  AppDimensions.paddingPageH,
        top:    AppDimensions.spacingXl,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppDimensions.spacingXl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Modifier le profil',
                    style: Theme.of(context).textTheme.titleLarge),
                TextButton(
                  onPressed: _loading ? null : _save,
                  child: const Text('Enregistrer'),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spacingL),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom affiché',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            TextField(
              controller: _usernameCtrl,
              decoration: const InputDecoration(
                labelText: "Nom d'utilisateur (@pseudo)",
                prefixIcon: Icon(Icons.alternate_email_rounded),
                hintText: 'ex: alex_douala',
              ),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            DropdownButtonFormField<String>(
              initialValue: _city,
              decoration: const InputDecoration(
                labelText: 'Ville',
                prefixIcon: Icon(Icons.location_city_rounded),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Non spécifiée')),
                ...['Douala', 'Yaoundé', 'Bafoussam', 'Bamenda', 'Garoua',
                    'Maroua', 'Ngaoundéré', 'Bertoua', 'Ebolowa', 'Kribi',
                    'Limbe', 'Buea', 'Kumba', 'Nkongsamba', 'Dschang',
                    'Foumban', 'Edéa', 'Loum', 'Mbouda', 'Sangmélima']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c))),
              ],
              onChanged: (v) => setState(() => _city = v),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            TextField(
              controller: _bioCtrl,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Biographie',
                prefixIcon: Icon(Icons.info_outline_rounded),
                hintText:   'Parlez-nous de vous...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppDimensions.spacingL),
            if (_loading)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
