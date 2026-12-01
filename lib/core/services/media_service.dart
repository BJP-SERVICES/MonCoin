import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import '../../shared/models/post_media.dart';
import '../config/app_config.dart';

/// Représente un média traité, compressé et prêt pour l'upload (Web & Mobile).
class ProcessedMedia {
  final File file;
  final File? thumbnailFile;
  final Uint8List? bytes;
  final Uint8List? thumbnailBytes;
  final String? webPath;
  final MediaType mediaType;
  final int fileSizeBytes;
  final int? width;
  final int? height;
  final int? durationSeconds;

  const ProcessedMedia({
    required this.file,
    this.thumbnailFile,
    this.bytes,
    this.thumbnailBytes,
    this.webPath,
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
      final processed = await _processImageXFile(xFile);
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
    return _processImageXFile(single);
  }

  // ── Sélection de vidéo ──────────────────────────────────────
  Future<ProcessedMedia?> pickVideo({ImageSource source = ImageSource.gallery}) async {
    final pickedFile = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(seconds: AppConfig.maxVideoDurationSeconds),
    );

    if (pickedFile == null) return null;
    return _processVideoXFile(pickedFile);
  }

  // ── Traitement d'image (Web & Mobile avec fallback sûr) ─────
  Future<ProcessedMedia?> _processImageXFile(XFile xFile) async {
    if (kIsWeb) {
      final bytes = await xFile.readAsBytes();
      return ProcessedMedia(
        file: File(xFile.path),
        bytes: bytes,
        webPath: xFile.path,
        mediaType: MediaType.image,
        fileSizeBytes: bytes.length,
      );
    }

    final compressed = await _compressImage(File(xFile.path));
    if (compressed != null) return compressed;

    // Fallback sans compression si le plugin natif échoue
    final bytes = await xFile.readAsBytes();
    return ProcessedMedia(
      file: File(xFile.path),
      bytes: bytes,
      mediaType: MediaType.image,
      fileSizeBytes: bytes.length,
    );
  }

  // ── Traitement de vidéo (Web & Mobile avec fallback sûr) ────
  Future<ProcessedMedia?> _processVideoXFile(XFile xFile) async {
    if (kIsWeb) {
      final bytes = await xFile.readAsBytes();
      const maxWebBytes = 50 * 1024 * 1024; // 50 Mo max
      if (bytes.length > maxWebBytes) {
        throw Exception('La vidéo dépasse la taille maximale autorisée (50 Mo).');
      }
      return ProcessedMedia(
        file: File(xFile.path),
        bytes: bytes,
        webPath: xFile.path,
        mediaType: MediaType.video,
        fileSizeBytes: bytes.length,
      );
    }

    try {
      return await _compressVideo(File(xFile.path));
    } catch (e) {
      if (e.toString().contains('durée maximale')) rethrow;
      // Fallback si VideoCompress échoue sur un appareil spécifique
      final bytes = await xFile.readAsBytes();
      return ProcessedMedia(
        file: File(xFile.path),
        bytes: bytes,
        mediaType: MediaType.video,
        fileSizeBytes: bytes.length,
      );
    }
  }

  // ── Compression d'image (Mobile) ────────────────────────────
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
        keepExif: false,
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
      final bytes = await compressedFile.readAsBytes();
      final thumbBytes = thumbFile != null ? await thumbFile.readAsBytes() : null;

      return ProcessedMedia(
        file: compressedFile,
        thumbnailFile: thumbFile,
        bytes: bytes,
        thumbnailBytes: thumbBytes,
        mediaType: MediaType.image,
        fileSizeBytes: bytes.length,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Compression de vidéo (Mobile) ───────────────────────────
  Future<ProcessedMedia?> _compressVideo(File file) async {
    try {
      final mediaInfo = await VideoCompress.getMediaInfo(file.path);
      final duration = (mediaInfo.duration ?? 0) ~/ 1000;

      if (duration > AppConfig.maxVideoDurationSeconds + 2) {
        throw Exception(
          'La vidéo dépasse la durée maximale autorisée (${AppConfig.maxVideoDurationSeconds} secondes).',
        );
      }

      final thumbFile = await VideoCompress.getFileThumbnail(
        file.path,
        quality: 80,
      );

      final info = await VideoCompress.compressVideo(
        file.path,
        quality: VideoQuality.MediumQuality,
        deleteOrigin: false,
        includeAudio: true,
      );

      final finalFile = info?.file ?? file;
      final bytes = await finalFile.readAsBytes();
      final thumbBytes = await thumbFile.readAsBytes();

      return ProcessedMedia(
        file: finalFile,
        thumbnailFile: thumbFile,
        bytes: bytes,
        thumbnailBytes: thumbBytes,
        mediaType: MediaType.video,
        fileSizeBytes: bytes.length,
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
    if (kIsWeb) return;
    try {
      await VideoCompress.deleteAllCache();
    } catch (_) {}
  }
}
