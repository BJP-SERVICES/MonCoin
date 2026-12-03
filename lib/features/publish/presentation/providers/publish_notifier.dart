import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/media_service.dart';
import '../../../../shared/models/post.dart';
import '../../data/services/publish_service.dart';

/// État de l'écran de création d'une publication.
class PublishState {
  final List<ProcessedMedia> mediaList;
  final bool isCompressing;
  final bool isUploading;
  final double uploadProgress;
  final MobiLocation? location;
  final bool attachLocation;
  final String? error;
  final bool isSuccess;

  const PublishState({
    this.mediaList = const [],
    this.isCompressing = false,
    this.isUploading = false,
    this.uploadProgress = 0.0,
    this.location,
    this.attachLocation = false,
    this.error,
    this.isSuccess = false,
  });

  PublishState copyWith({
    List<ProcessedMedia>? mediaList,
    bool? isCompressing,
    bool? isUploading,
    double? uploadProgress,
    MobiLocation? location,
    bool? attachLocation,
    String? error,
    bool? isSuccess,
  }) {
    return PublishState(
      mediaList:      mediaList ?? this.mediaList,
      isCompressing:  isCompressing ?? this.isCompressing,
      isUploading:    isUploading ?? this.isUploading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      location:       location ?? this.location,
      attachLocation: attachLocation ?? this.attachLocation,
      error:          error,
      isSuccess:      isSuccess ?? this.isSuccess,
    );
  }
}

class PublishNotifier extends StateNotifier<PublishState> {
  PublishNotifier() : super(const PublishState());

  static const int maxPhotos = 3;

  final MediaService _mediaService = MediaService.instance;
  final LocationService _locationService = LocationService.instance;
  final PublishService _publishService = PublishService.instance;

  bool _cancelled = false;

  // ── Sélection de photos (max 3) ─────────────────────────────
  Future<void> pickImages({ImageSource source = ImageSource.gallery}) async {
    // Si une vidéo était présente, on bascule vers les photos
    final existingImages = state.mediaList.where((m) => m.isImage).toList();
    if (existingImages.length >= maxPhotos) {
      state = state.copyWith(
        error: 'Vous avez déjà atteint le maximum de $maxPhotos photos.',
      );
      return;
    }

    final remainingSlots = maxPhotos - existingImages.length;
    state = state.copyWith(isCompressing: true, error: null);
    try {
      final processed = await _mediaService.pickImages(
        source: source,
        maxImages: remainingSlots,
      );

      if (processed.isNotEmpty) {
        final toAdd = processed.take(remainingSlots).toList();
        state = state.copyWith(
          mediaList: [...existingImages, ...toAdd],
          isCompressing: false,
        );
      } else {
        state = state.copyWith(isCompressing: false);
      }
    } catch (e) {
      state = state.copyWith(
        isCompressing: false,
        error: 'Erreur lors de la sélection des images.',
      );
    }
  }

  // ── Remplacement d'une photo spécifique ─────────────────────
  Future<void> replaceImage(int index, {ImageSource source = ImageSource.gallery}) async {
    if (index < 0 || index >= state.mediaList.length) return;
    state = state.copyWith(isCompressing: true, error: null);
    try {
      final single = await _mediaService.pickSingleImage(source: source);
      if (single != null) {
        final updated = List<ProcessedMedia>.from(state.mediaList);
        updated[index] = single;
        state = state.copyWith(
          mediaList: updated,
          isCompressing: false,
        );
      } else {
        state = state.copyWith(isCompressing: false);
      }
    } catch (e) {
      state = state.copyWith(
        isCompressing: false,
        error: "Erreur lors du remplacement de l'image.",
      );
    }
  }

  // ── Sélection / Remplacement de vidéo ───────────────────────
  Future<ProcessedMedia?> pickVideo({ImageSource source = ImageSource.gallery}) async {
    state = state.copyWith(isCompressing: true, error: null);
    try {
      final processed = await _mediaService.pickVideo(source: source);
      if (processed != null) {
        // Une vidéo remplace tous les médias précédents (format soit 1 vidéo, soit 1 à 3 photos)
        state = state.copyWith(
          mediaList: [processed],
          isCompressing: false,
        );
        return processed;
      } else {
        state = state.copyWith(isCompressing: false);
        return null;
      }
    } catch (e) {
      state = state.copyWith(
        isCompressing: false,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  // ── Suppression d'un média sélectionné ──────────────────────
  void removeMedia(int index) {
    if (index >= 0 && index < state.mediaList.length) {
      final updated = List<ProcessedMedia>.from(state.mediaList)..removeAt(index);
      state = state.copyWith(mediaList: updated);
    }
  }

  // ── Activation / Désactivation du GPS ───────────────────────
  Future<void> toggleLocation() async {
    if (state.attachLocation) {
      state = state.copyWith(attachLocation: false, location: null);
      return;
    }

    state = state.copyWith(isCompressing: true);
    final loc = await _locationService.getCurrentLocation();
    state = state.copyWith(
      isCompressing: false,
      attachLocation: loc != null,
      location: loc,
      error: loc == null ? 'Position GPS non disponible ou refusée.' : null,
    );
  }

  // ── Position choisie manuellement sur la carte (si pas sur place) ──
  Future<void> setManualLocation(
    double latitude,
    double longitude, {
    String? fallbackCity,
  }) async {
    String? detectedCity = fallbackCity;
    try {
      detectedCity = await _locationService.detectCityFromCoordinates(latitude, longitude);
    } catch (_) {}

    state = state.copyWith(
      attachLocation: true,
      location: MobiLocation(
        latitude: latitude,
        longitude: longitude,
        city: detectedCity,
      ),
      error: null,
    );
  }

  // ── Annulation de l'upload ──────────────────────────────────
  void cancelUpload() {
    _cancelled = true;
    state = state.copyWith(
      isUploading: false,
      uploadProgress: 0.0,
      error: 'Envoi annulé.',
    );
  }

  // ── Soumission de la publication ────────────────────────────
  Future<Post?> submitPost({
    required String placeName,
    required String title,
    String? description,
    required String city,
    int? categoryId,
    bool allowDownload = true,
  }) async {
    if (state.mediaList.isEmpty) {
      state = state.copyWith(error: 'Ajoutez au moins une photo ou une vidéo.');
      return null;
    }

    _cancelled = false;
    state = state.copyWith(isUploading: true, uploadProgress: 0.0, error: null);

    try {
      final post = await _publishService.createPost(
        placeName:   placeName,
        title:       title,
        description: description,
        city:        city,
        categoryId:  categoryId,
        latitude:    state.attachLocation ? state.location?.latitude : null,
        longitude:     state.attachLocation ? state.location?.longitude : null,
        mediaList:     state.mediaList,
        allowDownload: allowDownload,
        onProgress:    (prog) {
          if (!_cancelled) {
            state = state.copyWith(uploadProgress: prog);
          }
        },
        isCancelled: () => _cancelled,
      );

      state = state.copyWith(
        isUploading: false,
        uploadProgress: 1.0,
        isSuccess: true,
      );
      return post;
    } catch (e) {
      state = state.copyWith(
        isUploading: false,
        uploadProgress: 0.0,
        error: e.toString().replaceAll('Exception: ', ''),
      );
      return null;
    }
  }

  // ── Réinitialisation ────────────────────────────────────────
  void reset() {
    _cancelled = false;
    state = const PublishState();
  }
}

final publishProvider =
    StateNotifierProvider.autoDispose<PublishNotifier, PublishState>((ref) {
  return PublishNotifier();
});
