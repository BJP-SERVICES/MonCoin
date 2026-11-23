import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import '../../shared/models/post_media.dart';
import '../config/app_config.dart';

/// Représente un média traité, compressé et prêt pour l'upload.
class ProcessedMedia {
  final File file;
  final File? thumbnailFile;
  final MediaType mediaType;
  final int fileSizeBytes;
  final int? width;
  final int? height;
  final int? durationSeconds;

  const ProcessedMedia({
    required this.file,
    this.thumbnailFile,
    required this.mediaType,
    required this.fileSizeBytes,
    this.width,
    this.height,
    this.durationSeconds,
  });

  bool get isVideo => mediaType == MediaType.video;
  bool get isImage => mediaType == MediaType.image;

  String get formattedSize {
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} Ko';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  }
}

/// Service de capture, compression et optimisation des médias dans MOBI.
class MediaService {
  MediaService._();
  static final MediaService instance = MediaService._();

  final ImagePicker _picker = ImagePicker();

  // ── Sélection de photos ─────────────────────────────────────
  Future<List<ProcessedMedia>> pickImages({
    ImageSource source = ImageSource.gallery,
    int maxImages = 3,
  }) async {
    final List<XFile> pickedFiles;
    if (source == ImageSource.camera) {
      final single = await _picker.pickImage(source: ImageSource.camera);
      pickedFiles = single != null ? [single] : [];
    } else {
      pickedFiles = await _picker.pickMultiImage(limit: maxImages);
    }

    if (pickedFiles.isEmpty) return [];

    final List<ProcessedMedia> results = [];
    final toProcess = pickedFiles.take(maxImages);
    for (final xFile in toProcess) {
      final processed = await _compressImage(File(xFile.path));
      if (processed != null) {
        results.add(processed);
      }
    }
    return results;
  }

  // ── Sélection d'une seule photo (remplacement) ──────────────
  Future<ProcessedMedia?> pickSingleImage({ImageSource source = ImageSource.gallery}) async {
    final single = await _picker.pickImage(source: source);
    if (single == null) return null;
    return _compressImage(File(single.path));
  }

  // ── Sélection de vidéo ──────────────────────────────────────
  Future<ProcessedMedia?> pickVideo({ImageSource source = ImageSource.gallery}) async {
    final pickedFile = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(seconds: AppConfig.maxVideoDurationSeconds),
    );

    if (pickedFile == null) return null;
    return _compressVideo(File(pickedFile.path));
  }

  // ── Compression d'image ─────────────────────────────────────
  Future<ProcessedMedia?> _compressImage(File file) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final targetPath =
          '${tempDir.path}/mobi_img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final thumbPath =
          '${tempDir.path}/mobi_thumb_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // 1. Compression de l'image principale (max 1600px, 85% qualité, suppression EXIF GPS)
      final compressedXFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        minWidth: AppConfig.maxImageResolution,
        minHeight: AppConfig.maxImageResolution,
        quality: AppConfig.imageCompressionQuality,
        keepExif: false, // Supprime les métadonnées GPS privées
      );

      if (compressedXFile == null) return null;

      // 2. Création de la miniature (300px)
      final thumbXFile = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        thumbPath,
        minWidth: 300,
        minHeight: 300,
        quality: 70,
        keepExif: false,
      );

      final compressedFile = File(compressedXFile.path);
      final thumbFile = thumbXFile != null ? File(thumbXFile.path) : null;
      final size = await compressedFile.length();

      return ProcessedMedia(
        file: compressedFile,
        thumbnailFile: thumbFile,
        mediaType: MediaType.image,
        fileSizeBytes: size,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Compression de vidéo ────────────────────────────────────
  Future<ProcessedMedia?> _compressVideo(File file) async {
    try {
      // 1. Récupération des informations sur la vidéo
      final mediaInfo = await VideoCompress.getMediaInfo(file.path);
      final duration = (mediaInfo.duration ?? 0) ~/ 1000;

      // Vérification de la limite de 60 secondes
      if (duration > AppConfig.maxVideoDurationSeconds + 2) {
        throw Exception(
          'La vidéo dépasse la durée maximale autorisée (${AppConfig.maxVideoDurationSeconds} secondes).',
        );
      }

      // 2. Génération de la miniature
      final thumbFile = await VideoCompress.getFileThumbnail(
        file.path,
        quality: 80,
      );

      // 3. Compression de la vidéo en 720p / H.264
      final info = await VideoCompress.compressVideo(
        file.path,
        quality: VideoQuality.MediumQuality,
        deleteOrigin: false,
        includeAudio: true,
      );

      final finalFile = info?.file ?? file;
      final size = await finalFile.length();

      return ProcessedMedia(
        file: finalFile,
        thumbnailFile: thumbFile,
        mediaType: MediaType.video,
        fileSizeBytes: size,
        width: info?.width,
        height: info?.height,
        durationSeconds: duration,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Nettoyage du cache vidéo temporaire
  Future<void> clearCache() async {
    try {
      await VideoCompress.deleteAllCache();
    } catch (_) {}
  }
}
