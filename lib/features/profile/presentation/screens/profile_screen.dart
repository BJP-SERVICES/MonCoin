import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../shared/models/user_profile.dart';
import '../../../auth/data/services/profile_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authStatus = ref.watch(authStatusProvider);
    final profile    = ref.watch(currentProfileProvider);

    if (authStatus == MobiAuthStatus.authenticated && profile != null) {
      return _AuthenticatedProfileView(profile: profile);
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
      body: CustomScrollView(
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

                  // Publications (placeholder Phase 3)
                  Text(
                    'Mes publications',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppDimensions.spacingXl),
                  MobiEmptyState(
                    icon:     Icons.photo_library_outlined,
                    title:    'Aucune publication',
                    subtitle: 'Partagez vos découvertes avec la communauté\u00a0!',
                    actionLabel: 'Publier',
                    onAction: () => context.go(RouteNames.publish),
                  ),
                ],
              ),
            ),
          ),
        ],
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
        _Stat(label: 'Publications', count: 0),
        _Stat(label: 'Abonnés',      count: profile.followersCount),
        _Stat(label: 'Abonnements',  count: profile.followingCount),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int    count;
  const _Stat({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary),
        ),
      ],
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
  late final TextEditingController _bioCtrl;
  String? _city;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.displayName);
    _bioCtrl  = TextEditingController(text: widget.profile.bio ?? '');
    _city     = widget.profile.city.isEmpty ? null : widget.profile.city;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      MobiSnackbar.error(context, 'Le nom affiché est obligatoire.');
      return;
    }
    setState(() => _loading = true);
    try {
      final updated = widget.profile.copyWith(
        displayName: _nameCtrl.text.trim(),
        bio:         _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
        city:        _city ?? '',
      );
      final savedProfile =
          await ref.read(profileServiceProvider).updateProfile(updated);
      ref.read(authProvider.notifier).updateLocalProfile(savedProfile);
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
    );
  }
}
