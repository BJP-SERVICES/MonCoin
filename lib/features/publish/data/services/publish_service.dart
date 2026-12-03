import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/services/media_service.dart';
import '../../../../shared/models/post.dart';

/// Service gérant l'upload vers Supabase Storage et l'enregistrement
/// de la publication et de ses médias dans PostgreSQL.
class PublishService {
  PublishService._();
  static final PublishService instance = PublishService._();

  SupabaseClient get _client => Supabase.instance.client;
  final Uuid _uuid = const Uuid();

  /// Publie un nouveau post avec ses médias optimisés.
  /// Notifie l'avancement via [onProgress] (0.0 -> 1.0).
  Future<Post> createPost({
    required String placeName,
    required String title,
    String? description,
    required String city,
    int? categoryId,
    double? latitude,
    double? longitude,
    required List<ProcessedMedia> mediaList,
    bool allowDownload = true,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Vous devez être connecté pour publier.');
    }

    if (mediaList.isEmpty) {
      throw Exception('Veuillez ajouter au moins une photo ou une vidéo.');
    }

    final postId = _uuid.v4();
    onProgress?.call(0.05);

    // 1. Enregistrement ou mise à jour du lieu dans 'places'
    String? placeId;
    try {
      final existingPlace = await _client
          .from('places')
          .select('id')
          .eq('name', placeName.trim())
          .eq('city', city.trim())
          .maybeSingle();

      if (existingPlace != null) {
        placeId = existingPlace['id'] as String;
      } else {
        final newPlace = await _client
            .from('places')
            .insert({
              'name':        placeName.trim(),
              'category_id': categoryId,
              'city':        city.trim(),
              'latitude':    latitude,
              'longitude':   longitude,
              'created_by':  user.id,
            })
            .select('id')
            .single();
        placeId = newPlace['id'] as String;
      }
    } catch (_) {
      // Si la création du lieu échoue, on continue sans bloquer la publication
    }

    if (isCancelled?.call() == true) {
      throw Exception('Publication annulée.');
    }
    onProgress?.call(0.15);

    // 2. Upload des fichiers médias vers Supabase Storage
    final List<Map<String, dynamic>> uploadedMediaJson = [];
    final totalSteps = mediaList.length;

    for (int i = 0; i < mediaList.length; i++) {
      if (isCancelled?.call() == true) {
        throw Exception('Publication annulée.');
      }

      final media = mediaList[i];
      final mediaId = _uuid.v4();
      final ext = media.isVideo ? 'mp4' : 'jpg';
      final storagePath = '${user.id}/$postId/$mediaId.$ext';

      // Upload du fichier principal (uploadBinary fonctionne sur Web & Mobile)
      final fileBytes = media.bytes ?? await media.file.readAsBytes();
      await _client.storage.from('posts').uploadBinary(
            storagePath,
            fileBytes,
            fileOptions: FileOptions(
              contentType: media.isVideo ? 'video/mp4' : 'image/jpeg',
              upsert: true,
            ),
          );

      final mediaUrl = _client.storage.from('posts').getPublicUrl(storagePath);

      // Upload de la miniature si disponible
      String? thumbUrl;
      final thumbBytes = media.thumbnailBytes ??
          (media.thumbnailFile != null ? await media.thumbnailFile!.readAsBytes() : null);
      if (thumbBytes != null) {
        final thumbPath = '${user.id}/$postId/${mediaId}_thumb.jpg';
        await _client.storage.from('posts').uploadBinary(
              thumbPath,
              thumbBytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );
        thumbUrl = _client.storage.from('posts').getPublicUrl(thumbPath);
      }

      uploadedMediaJson.add({
        'id':               mediaId,
        'post_id':          postId,
        'media_type':       media.mediaType.toDbString(),
        'url':              mediaUrl,
        'thumbnail_url':    thumbUrl,
        'width':            media.width,
        'height':           media.height,
        'duration_seconds': media.durationSeconds,
        'file_size_bytes':  media.fileSizeBytes,
        'sort_order':       i,
      });

      final currentRatio = 0.15 + (0.70 * ((i + 1) / totalSteps));
      onProgress?.call(currentRatio);
    }

    if (isCancelled?.call() == true) {
      throw Exception('Publication annulée.');
    }

    // 3. Insertion de la publication dans 'posts'
    final postInsertData = {
      'id':           postId,
      'user_id':      user.id,
      'place_id':     placeId,
      'place_name':   placeName.trim(),
      'title':        title.trim(),
      'description':  description?.trim().isNotEmpty == true ? description!.trim() : null,
      'city':         city.trim(),
      'category_id':  categoryId,
      'latitude':       latitude,
      'longitude':      longitude,
      'is_published':   true,
      'allow_download': allowDownload,
    };

    dynamic postResponse;
    try {
      postResponse =
          await _client.from('posts').insert(postInsertData).select().single();
    } catch (_) {
      // Fallback si la colonne allow_download n'est pas encore ajoutée en base
      postInsertData.remove('allow_download');
      postResponse =
          await _client.from('posts').insert(postInsertData).select().single();
    }

    onProgress?.call(0.90);

    // 4. Insertion des métadonnées des médias dans 'post_media'
    if (uploadedMediaJson.isNotEmpty) {
      await _client.from('post_media').insert(uploadedMediaJson);
    }

    onProgress?.call(1.0);

    return Post.fromJson(Map<String, dynamic>.from(postResponse as Map));
  }

  // ── Suppression d'une publication (auteur ou admin) ─────────
  Future<void> deletePost(String postId, {String? postAuthorId}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non connecté.');

    final authorId = postAuthorId ?? user.id;

    // 1. Nettoyage opportuniste des fichiers dans Supabase Storage
    try {
      final mediaRes = await _client
          .from('post_media')
          .select('url, thumbnail_url')
          .eq('post_id', postId);
      final mediaList = (mediaRes as List<dynamic>?) ?? [];
      final List<String> pathsToDelete = [];

      for (final m in mediaList) {
        final url = m['url'] as String?;
        final thumb = m['thumbnail_url'] as String?;
        if (url != null) {
          final path = _extractStoragePath(url, 'posts');
          if (path != null) pathsToDelete.add(path);
        }
        if (thumb != null) {
          final path = _extractStoragePath(thumb, 'posts');
          if (path != null) pathsToDelete.add(path);
        }
      }

      if (pathsToDelete.isNotEmpty) {
        await _client.storage.from('posts').remove(pathsToDelete);
      }
    } catch (_) {
      // Nettoyage storage opportuniste, ne bloque pas la suppression DB
    }

    // 2. Suppression en base de données
    final isAuthor = authorId == user.id;
    if (isAuthor) {
      await _client.from('posts').delete().eq('id', postId).eq('user_id', user.id);
    } else {
      // Modérateur ou Super Admin
      try {
        await _client.rpc('admin_delete_post', params: {'p_post_id': postId});
      } catch (_) {
        try {
          await _client.from('posts').delete().eq('id', postId);
        } catch (_) {
          // Fallback : masquer la publication
          await _client.from('posts').update({'is_published': false}).eq('id', postId);
        }
      }
    }
  }

  static String? _extractStoragePath(String publicUrl, String bucket) {
    try {
      final uri = Uri.parse(publicUrl);
      final marker = '/storage/v1/object/public/$bucket/';
      final index = uri.path.indexOf(marker);
      if (index != -1) {
        return uri.path.substring(index + marker.length);
      }
    } catch (_) {}
    return null;
  }

  // ── Modification de la description/titre ─────────────────────
  Future<void> updatePost({
    required String postId,
    required String title,
    String? description,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Non connecté.');

    await _client.from('posts').update({
      'title':       title.trim(),
      'description': description?.trim(),
      'updated_at':  DateTime.now().toIso8601String(),
    }).eq('id', postId).eq('user_id', user.id);
  }
}
