import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/widgets/mobi_empty_state.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/services/location_service.dart';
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
  bool _allowDownload = true;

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
                    city:          _city,
                    categoryId:    _categoryId,
                    allowDownload: _allowDownload,
                  );

              if (post != null && mounted) {
                MobiSnackbar.success(context, 'Publication partagée avec succès !');
                ref.read(publishProvider.notifier).reset();
                ref.read(authProvider.notifier).refreshProfile();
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
          child: ResponsiveCenter(
            maxWidth: 640,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      state.mediaList.isNotEmpty && state.mediaList.first.isVideo
                          ? 'Vidéo attachée (1/1)'
                          : 'Photos (${state.mediaList.length}/3)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    if (state.mediaList.isEmpty || !state.mediaList.first.isVideo)
                      Text(
                        '${3 - state.mediaList.length} restante(s)',
                        style: TextStyle(
                          fontSize: 12,
                          color: state.mediaList.length >= 3
                              ? AppColors.textSecondary
                              : AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spacingM),

                if (state.mediaList.isNotEmpty) ...[
                  SizedBox(
                    height: 150,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: state.mediaList.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, index) {
                        final media = state.mediaList[index];
                        return _MediaPreviewCard(
                          media: media,
                          onTap: () {
                            if (media.isVideo) {
                              _openVideoPreview(media, index);
                            } else {
                              _openPhotoPreview(media, index);
                            }
                          },
                          onReplace: state.isUploading || state.isCompressing
                              ? null
                              : () => _showReplaceSourceDialog(index: index, isVideo: media.isVideo),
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
                        label: Text(
                          state.mediaList.length >= 3
                              ? 'Limite (3/3)'
                              : 'Photos (max 3)',
                        ),
                        onPressed: state.isUploading ||
                                state.isCompressing ||
                                (state.mediaList.isNotEmpty && state.mediaList.first.isVideo) ||
                                state.mediaList.length >= 3
                            ? null
                            : () => _showMediaSourceDialog(isVideo: false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.videocam_outlined, size: 20),
                        label: const Text('Vidéo (60s max)'),
                        onPressed: state.isUploading ||
                                state.isCompressing ||
                                (state.mediaList.isNotEmpty && !state.mediaList.first.isVideo)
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

                // ── Position GPS ou Carte manuelle ────────────────
                Card(
                  elevation: 0,
                  color: AppColors.surfaceVariant,
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Attacher ma position GPS actuelle',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          state.attachLocation && state.location != null
                              ? 'Position sélectionnée : ${state.location!.city ?? _city} (${state.location!.latitude.toStringAsFixed(4)}, ${state.location!.longitude.toStringAsFixed(4)})'
                              : 'Activez si vous êtes actuellement sur place',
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
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.pin_drop_outlined, color: AppColors.primary),
                        title: const Text(
                          'Pas sur place ? Choisir sur la carte',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        subtitle: const Text(
                          'Pointez l\'endroit exact sur la carte du Cameroun',
                          style: TextStyle(fontSize: 11),
                        ),
                        trailing: const Icon(Icons.map_outlined, size: 18, color: AppColors.primary),
                        onTap: state.isUploading ? null : () => _openMapLocationPicker(context),
                      ),
                      if (state.mediaList.any((m) => m.isVideo)) ...[
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text(
                            'Autoriser l\'enregistrement de la vidéo',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          subtitle: Text(
                            _allowDownload
                                ? 'Les utilisateurs pourront enregistrer cette vidéo'
                                : 'Enregistrement désactivé par vous',
                            style: const TextStyle(fontSize: 11),
                          ),
                          secondary: Icon(
                            _allowDownload ? Icons.download_done_rounded : Icons.lock_outline_rounded,
                            color: _allowDownload ? AppColors.primary : AppColors.neutral500,
                          ),
                          value: _allowDownload,
                          activeThumbColor: AppColors.primary,
                          onChanged: state.isUploading
                              ? null
                              : (val) => setState(() => _allowDownload = val),
                        ),
                      ],
                    ],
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
      ),
    );
  }

  // ── Sélecteur manuel du lieu sur la carte ───────────────────
  Future<void> _openMapLocationPicker(BuildContext context) async {
    final cityCoords = LocationService.cameroonCityCoordinates[_city] ?? [4.0511, 9.7679];
    final currentLoc = ref.read(publishProvider).location;
    final initialLatLng = currentLoc != null
        ? LatLng(currentLoc.latitude, currentLoc.longitude)
        : LatLng(cityCoords[0], cityCoords[1]);

    final selected = await showModalBottomSheet<LatLng>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MapLocationPickerModal(
        initialCenter: initialLatLng,
        cityName: _city,
      ),
    );

    if (selected != null && mounted) {
      await ref.read(publishProvider.notifier).setManualLocation(
            selected.latitude,
            selected.longitude,
            fallbackCity: _city,
          );
      if (!mounted) return;
      final detected = ref.read(publishProvider).location?.city;
      if (detected != null && detected.isNotEmpty) {
        setState(() => _city = detected);
      }
      if (context.mounted) {
        MobiSnackbar.success(
          context,
          'Lieu pointé sur la carte (${detected ?? _city})',
        );
      }
    }
  }

  // ── Prévisualisation photo plein écran ──────────────────────
  void _openPhotoPreview(ProcessedMedia media, int index) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => _PhotoPreviewModal(
        media: media,
        onReplace: () {
          Navigator.pop(ctx);
          _showReplaceSourceDialog(index: index, isVideo: false);
        },
      ),
    );
  }

  // ── Prévisualisation vidéo interactive ──────────────────────
  void _openVideoPreview(ProcessedMedia media, int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _VideoPreviewModal(
        media: media,
        onReplace: () {
          Navigator.pop(ctx);
          _showReplaceSourceDialog(index: index, isVideo: true);
        },
        onDelete: () {
          Navigator.pop(ctx);
          ref.read(publishProvider.notifier).removeMedia(index);
        },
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
                onTap: () async {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    final video = await ref.read(publishProvider.notifier).pickVideo(source: ImageSource.gallery);
                    if (video != null && mounted) {
                      _openVideoPreview(video, 0);
                    }
                  } else {
                    ref.read(publishProvider.notifier).pickImages(source: ImageSource.gallery);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.secondary),
                title: Text(isVideo ? 'Filmer maintenant' : 'Prendre une photo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    final video = await ref.read(publishProvider.notifier).pickVideo(source: ImageSource.camera);
                    if (video != null && mounted) {
                      _openVideoPreview(video, 0);
                    }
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

  // ── Modale pour remplacer une photo ou vidéo spécifique ──────
  void _showReplaceSourceDialog({required int index, required bool isVideo}) {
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.sync_rounded, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      isVideo ? 'Remplacer la vidéo' : 'Remplacer cette photo',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                title: const Text('Choisir un remplacement dans la galerie'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    final video = await ref.read(publishProvider.notifier).pickVideo(source: ImageSource.gallery);
                    if (video != null && mounted) {
                      _openVideoPreview(video, 0);
                    }
                  } else {
                    ref.read(publishProvider.notifier).replaceImage(index, source: ImageSource.gallery);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.secondary),
                title: Text(isVideo ? 'Reprendre une vidéo' : 'Reprendre une photo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (isVideo) {
                    final video = await ref.read(publishProvider.notifier).pickVideo(source: ImageSource.camera);
                    if (video != null && mounted) {
                      _openVideoPreview(video, 0);
                    }
                  } else {
                    ref.read(publishProvider.notifier).replaceImage(index, source: ImageSource.camera);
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
  final VoidCallback onTap;
  final VoidCallback? onReplace;
  final VoidCallback? onDelete;

  const _MediaPreviewCard({
    required this.media,
    required this.onTap,
    this.onReplace,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ImageProvider? previewImage;
    if (media.thumbnailBytes != null) {
      previewImage = MemoryImage(media.thumbnailBytes!);
    } else if (media.isImage && media.bytes != null) {
      previewImage = MemoryImage(media.bytes!);
    } else if (!kIsWeb) {
      previewImage = FileImage(media.thumbnailFile ?? media.file);
    } else {
      previewImage = null;
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 125,
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.black87,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.2),
              image: previewImage != null
                  ? DecorationImage(
                      image: previewImage,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
          ),

          // Icône Play centrale si vidéo
          if (media.isVideo)
            Positioned.fill(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),

          // Bouton Remplacer en haut à gauche
          if (onReplace != null)
            Positioned(
              top: 6,
              left: 6,
              child: GestureDetector(
                onTap: onReplace,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(5),
                  child: const Icon(
                    Icons.sync_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Bouton Supprimer en haut à droite
          if (onDelete != null)
            Positioned(
              top: 6,
              right: 6,
              child: GestureDetector(
                onTap: onDelete,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(5),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Badge type média et taille en bas
          Positioned(
            bottom: 6,
            left: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    media.isVideo ? Icons.videocam_rounded : Icons.photo_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      media.formattedSize,
                      style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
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

// ── Modale Prévisualisation Vidéo Interactive ────────────────────
class _VideoPreviewModal extends StatefulWidget {
  final ProcessedMedia media;
  final VoidCallback onReplace;
  final VoidCallback onDelete;

  const _VideoPreviewModal({
    required this.media,
    required this.onReplace,
    required this.onDelete,
  });

  @override
  State<_VideoPreviewModal> createState() => _VideoPreviewModalState();
}

class _VideoPreviewModalState extends State<_VideoPreviewModal> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      final url = widget.media.webPath ?? widget.media.file.path;
      _controller = VideoPlayerController.networkUrl(Uri.parse(url));
    } else {
      _controller = VideoPlayerController.file(widget.media.file);
    }
    _controller.initialize().then((_) {
      if (mounted) {
        setState(() => _initialized = true);
        _controller.setLooping(true);
        _controller.play();
        _controller.addListener(_update);
      }
    });
  }

  void _update() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_update);
    _controller.dispose();
    super.dispose();
  }

  String _format(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final position = _controller.value.position;
    final duration = _controller.value.duration;
    final isPlaying = _controller.value.isPlaying;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.video_library_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'Prévisualisation de la vidéo',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Lecteur Vidéo
            Expanded(
              child: Center(
                child: _initialized
                    ? AspectRatio(
                        aspectRatio: _controller.value.aspectRatio.clamp(0.5, 2.0),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(_controller),
                            // Bouton Play/Pause
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  isPlaying ? _controller.pause() : _controller.play();
                                });
                              },
                              child: Container(
                                color: Colors.transparent,
                                child: !isPlaying
                                    ? Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                            // Bouton Mute
                            Positioned(
                              top: 10,
                              right: 10,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _isMuted = !_isMuted;
                                    _controller.setVolume(_isMuted ? 0.0 : 1.0);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const CircularProgressIndicator(color: AppColors.primary),
              ),
            ),

            // Slider & temps
            if (_initialized)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Text(_format(position), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    Expanded(
                      child: Slider(
                        value: duration.inMilliseconds > 0
                            ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                            : 0.0,
                        activeColor: AppColors.primary,
                        inactiveColor: Colors.white24,
                        onChanged: (v) {
                          _controller.seekTo(
                            Duration(milliseconds: (v * duration.inMilliseconds).round()),
                          );
                        },
                      ),
                    ),
                    Text(_format(duration), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),

            // Boutons d'actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white30),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Changer'),
                    onPressed: widget.onReplace,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Supprimer'),
                    onPressed: widget.onDelete,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Valider'),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Modale Prévisualisation Photo Plein Écran ────────────────────
class _PhotoPreviewModal extends StatelessWidget {
  final ProcessedMedia media;
  final VoidCallback onReplace;

  const _PhotoPreviewModal({
    required this.media,
    required this.onReplace,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: media.bytes != null
                    ? Image.memory(
                        media.bytes!,
                        fit: BoxFit.contain,
                      )
                    : Image.file(
                        media.file,
                        fit: BoxFit.contain,
                      ),
              ),
            ),
            // Barre supérieure
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    icon: const Icon(Icons.sync_rounded, size: 16),
                    label: const Text('Remplacer'),
                    onPressed: onReplace,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Modale Carte interactive pour pointer un lieu à distance ───────
class _MapLocationPickerModal extends StatefulWidget {
  final LatLng initialCenter;
  final String cityName;

  const _MapLocationPickerModal({
    required this.initialCenter,
    required this.cityName,
  });

  @override
  State<_MapLocationPickerModal> createState() => _MapLocationPickerModalState();
}

class _MapSearchResult {
  final String displayName;
  final double lat;
  final double lon;

  const _MapSearchResult({
    required this.displayName,
    required this.lat,
    required this.lon,
  });
}

class _MapLocationPickerModalState extends State<_MapLocationPickerModal> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  late LatLng _picked;
  bool _isSearching = false;
  List<_MapSearchResult> _results = [];
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _picked = widget.initialCenter;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = [];
        _searchError = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _performSearch(value.trim());
    });
  }

  Future<void> _performSearch(String rawQuery) async {
    if (rawQuery.isEmpty) return;
    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      // Favoriser le Cameroun (+ ville sélectionnée si besoin)
      final queryWithCity = rawQuery.toLowerCase().contains(widget.cityName.toLowerCase())
          ? rawQuery
          : '$rawQuery, ${widget.cityName}';

      var list = await _queryNominatim(queryWithCity);
      if (list.isEmpty && queryWithCity != rawQuery) {
        list = await _queryNominatim(rawQuery);
      }

      if (!mounted) return;
      setState(() {
        _results = list;
        _isSearching = false;
        _searchError = list.isEmpty ? 'Aucun lieu trouvé pour "$rawQuery".' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _searchError = 'Recherche indisponible. Vérifiez votre connexion.';
      });
    }
  }

  Future<List<_MapSearchResult>> _queryNominatim(String query) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'json',
      'countrycodes': 'cm',
      'limit': '6',
      'accept-language': 'fr',
    });
    final res = await http.get(uri, headers: {
      'User-Agent': 'MonCoinApp/1.0 (https://moncoin-biyogmam-test.netlify.app)',
    }).timeout(const Duration(seconds: 6));

    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as List<dynamic>;
    return data
        .map((e) {
          final map = e as Map<String, dynamic>;
          final lat = double.tryParse(map['lat']?.toString() ?? '');
          final lon = double.tryParse(map['lon']?.toString() ?? '');
          final name = map['display_name']?.toString() ?? '';
          if (lat == null || lon == null || name.isEmpty) return null;
          return _MapSearchResult(displayName: name, lat: lat, lon: lon);
        })
        .whereType<_MapSearchResult>()
        .toList();
  }

  void _selectResult(_MapSearchResult item) {
    final target = LatLng(item.lat, item.lon);
    setState(() {
      _picked = target;
      _results = [];
      _searchError = null;
      _searchCtrl.text = item.displayName.split(',').first;
    });
    _mapController.move(target, 16.0);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height * 0.84;
    return Container(
      height: h,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
            child: Row(
              children: [
                const Icon(Icons.pin_drop_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pointer le lieu sur la carte',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Recherchez un repère (carrefour, quartier) ou touchez la carte (${widget.cityName})',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // ── Barre de recherche de lieu / carrefour connu ──────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: (v) => _performSearch(v.trim()),
              decoration: InputDecoration(
                hintText: 'Ex: Carrefour Bastos, Akwa, Bonapriso...',
                hintStyle: const TextStyle(fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _results = [];
                                _searchError = null;
                              });
                            },
                          )
                        : null),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: widget.initialCenter,
                    initialZoom: 13.5,
                    onTap: (_, latLng) {
                      setState(() {
                        _picked = latLng;
                        _results = [];
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.moncoin.cameroon',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _picked,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.primary,
                            size: 44,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // ── Liste des résultats de recherche au-dessus de la carte ──
                if (_results.isNotEmpty || _searchError != null)
                  Positioned(
                    top: 8,
                    left: 12,
                    right: 12,
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 230),
                        child: _searchError != null
                            ? Padding(
                                padding: const EdgeInsets.all(14),
                                child: Text(
                                  _searchError!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: _results.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (context, idx) {
                                  final item = _results[idx];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.place_outlined,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                    title: Text(
                                      item.displayName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    onTap: () => _selectResult(item),
                                  );
                                },
                              ),
                      ),
                    ),
                  ),

                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      'Valider (${_picked.latitude.toStringAsFixed(4)}, ${_picked.longitude.toStringAsFixed(4)})',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, _picked),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
