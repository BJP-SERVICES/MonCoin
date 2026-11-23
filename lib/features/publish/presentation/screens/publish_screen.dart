import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/services/media_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/publish_notifier.dart';

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _formKey = GlobalKey<FormState>();
  final _placeCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _city = 'Douala';
  int? _categoryId;

  @override
  void dispose() {
    _placeCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // ── Confirmation et Envoi ───────────────────────────────────
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final state = ref.read(publishProvider);
    if (state.mediaList.isEmpty) {
      MobiSnackbar.warning(context, 'Ajoutez au moins une photo ou une vidéo.');
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer la publication'),
        content: Text(
          'Voulez-vous publier cette découverte pour "${_placeCtrl.text.trim()}" à $_city ?\n\n'
          '${state.mediaList.length} média(s) attaché(s).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final post = await ref.read(publishProvider.notifier).submitPost(
                    placeName:   _placeCtrl.text,
                    title:       _titleCtrl.text,
                    description: _descCtrl.text,
                    city:        _city,
                    categoryId:  _categoryId,
                  );

              if (post != null && mounted) {
                MobiSnackbar.success(context, 'Publication partagée avec succès !');
                ref.read(publishProvider.notifier).reset();
                context.go(RouteNames.home);
              }
            },
            child: const Text('Publier'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(isAuthenticatedProvider);
    final state = ref.watch(publishProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    // Écoute des erreurs éventuelles
    ref.listen(publishProvider, (_, next) {
      if (next.error != null) {
        MobiSnackbar.error(context, next.error!);
      }
    });

    // 1. Vue Visiteur non connecté
    if (!isAuth) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.navPublish), elevation: 0),
        body: MobiEmptyState(
          icon: Icons.add_photo_alternate_outlined,
          title: 'Partagez vos découvertes',
          subtitle:
              'Connectez-vous ou créez un compte MOBI pour faire découvrir '
              'les meilleurs restaurants, plages et loisirs du Cameroun.',
          actionLabel: AppStrings.signIn,
          onAction: () => context.push(RouteNames.signIn),
        ),
      );
    }

    // 2. Vue de publication connectée
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle publication'),
        elevation: 0,
        actions: [
          if (state.isUploading)
            TextButton(
              onPressed: () => ref.read(publishProvider.notifier).cancelUpload(),
              child: const Text('Annuler', style: TextStyle(color: AppColors.error)),
            )
          else
            TextButton(
              onPressed: state.isCompressing ? null : _submit,
              child: const Text('Publier', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingPageH),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Barre de progression d'upload ─────────────────
                if (state.isUploading) ...[
                  Card(
                    color: AppColors.primarySurface,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Envoi en cours...',
                                  style: TextStyle(fontWeight: FontWeight.w600)),
                              Text('${(state.uploadProgress * 100).toInt()}%',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: state.uploadProgress,
                            backgroundColor: Colors.white,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingL),
                ],

                if (state.isCompressing) ...[
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 12),
                          Text('Optimisation des médias en cours...',
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ],

                // ── Sélection et aperçu des médias ────────────────
                Text('Médias (Photos ou Vidéos)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppDimensions.spacingM),

                if (state.mediaList.isNotEmpty) ...[
                  SizedBox(
                    height: 140,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: state.mediaList.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, index) {
                        final media = state.mediaList[index];
                        return _MediaPreviewCard(
                          media: media,
                          onDelete: state.isUploading
                              ? null
                              : () => ref.read(publishProvider.notifier).removeMedia(index),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingL),
                ],

                // Boutons d'ajout
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined, size: 20),
                        label: const Text('Photos'),
                        onPressed: state.isUploading || state.isCompressing
                            ? null
                            : () => _showMediaSourceDialog(isVideo: false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.videocam_outlined, size: 20),
                        label: const Text('Vidéo (60s max)'),
                        onPressed: state.isUploading || state.isCompressing
                            ? null
                            : () => _showMediaSourceDialog(isVideo: true),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppDimensions.spacingXxl),

                // ── Nom du lieu ───────────────────────────────────
                TextFormField(
                  controller: _placeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom du lieu',
                    hintText: 'ex: Plage de Grand Batanga, Glacier Moderne...',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 2) {
                      return 'Veuillez saisir le nom du lieu (2 caractères min).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Titre de la publication ───────────────────────
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Titre de la découverte',
                    hintText: 'ex: Un cadre idyllique pour le weekend',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 3) {
                      return 'Veuillez saisir un titre (3 caractères min).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Catégorie ─────────────────────────────────────
                categoriesAsync.when(
                  data: (categories) {
                    return DropdownButtonFormField<int>(
                      initialValue: _categoryId,
                      decoration: const InputDecoration(
                        labelText: 'Catégorie',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: categories.map((cat) {
                        return DropdownMenuItem<int>(
                          value: cat.id,
                          child: Text('${cat.icon}  ${cat.nameFr}'),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _categoryId = val),
                    );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Ville ─────────────────────────────────────────
                DropdownButtonFormField<String>(
                  key: ValueKey(_city),
                  initialValue: _city,
                  decoration: const InputDecoration(
                    labelText: 'Ville au Cameroun',
                    prefixIcon: Icon(Icons.location_city_rounded),
                  ),
                  items: {
                    ...AppStrings.cameroonCities,
                    if (_city.isNotEmpty) _city,
                  }.map((c) {
                    return DropdownMenuItem<String>(
                      value: c,
                      child: Text(c),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _city = val);
                  },
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Description libre ─────────────────────────────
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Description (facultative)',
                    hintText: 'Prix indicatifs, ambiance, conseils pratiques...',
                    prefixIcon: Icon(Icons.notes_rounded),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),

                // ── Position GPS ──────────────────────────────────
                Card(
                  elevation: 0,
                  color: AppColors.surfaceVariant,
                  child: SwitchListTile(
                    title: const Text('Attacher les coordonnées GPS',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      state.attachLocation && state.location != null
                          ? 'Position et ville détectées : ${state.location!.city ?? _city} (${state.location!.latitude.toStringAsFixed(4)}, ${state.location!.longitude.toStringAsFixed(4)})'
                          : 'Détection automatique de la position et de la ville',
                      style: const TextStyle(fontSize: 12),
                    ),
                    secondary: Icon(
                      Icons.my_location_rounded,
                      color: state.attachLocation ? AppColors.primary : AppColors.neutral500,
                    ),
                    value: state.attachLocation,
                    activeThumbColor: AppColors.primary,
                    onChanged: state.isUploading
                        ? null
                        : (_) async {
                            final messenger = ScaffoldMessenger.of(context);
                            await ref.read(publishProvider.notifier).toggleLocation();
                            if (!mounted) return;
                            final loc = ref.read(publishProvider).location;
                            if (loc?.city != null) {
                              final detectedCity = loc!.city!;
                              setState(() {
                                _city = detectedCity;
                              });
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('Position GPS et ville détectée : $detectedCity'),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            }
                          },
                  ),
                ),

                const SizedBox(height: AppDimensions.spacingXxl),

                // Bouton principal de soumission
                MobiButton(
                  label: 'Partager cette découverte',
                  onPressed: state.isUploading || state.isCompressing ? null : _submit,
                  isLoading: state.isUploading,
                  icon: Icons.send_rounded,
                ),

                const SizedBox(height: AppDimensions.spacingXxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Modale de choix de la source (Galerie ou Caméra) ─────────
  void _showMediaSourceDialog({required bool isVideo}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                title: const Text('Choisir dans la galerie'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    ref.read(publishProvider.notifier).pickVideo(source: ImageSource.gallery);
                  } else {
                    ref.read(publishProvider.notifier).pickImages(source: ImageSource.gallery);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.secondary),
                title: Text(isVideo ? 'Filmer maintenant' : 'Prendre une photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    ref.read(publishProvider.notifier).pickVideo(source: ImageSource.camera);
                  } else {
                    ref.read(publishProvider.notifier).pickImages(source: ImageSource.camera);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Carte d'aperçu d'un média sélectionné ─────────────────────────
class _MediaPreviewCard extends StatelessWidget {
  final ProcessedMedia media;
  final VoidCallback? onDelete;

  const _MediaPreviewCard({required this.media, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 140,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.black12,
            image: DecorationImage(
              image: FileImage(media.thumbnailFile ?? media.file),
              fit: BoxFit.cover,
            ),
          ),
        ),
        // Badge type média et taille
        Positioned(
          bottom: 6,
          left: 6,
          right: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  media.isVideo ? Icons.videocam : Icons.photo,
                  size: 12,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    media.formattedSize,
                    style: const TextStyle(fontSize: 10, color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        // Bouton de suppression
        if (onDelete != null)
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(4),
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}
