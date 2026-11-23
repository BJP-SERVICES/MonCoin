import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/core/services/media_service.dart';
import 'package:mobi/shared/models/place.dart';
import 'package:mobi/shared/models/post.dart';
import 'package:mobi/shared/models/post_media.dart';

void main() {
  group('Place Model', () {
    final now = DateTime.now();
    final json = {
      'id': 'place-uuid-1234',
      'name': 'Chutes de la Lobé',
      'category_id': 3,
      'city': 'Kribi',
      'address': 'Route de Campo',
      'latitude': 2.8833,
      'longitude': 9.9000,
      'created_by': 'user-uuid-5678',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    test('désérialisation JSON correcte', () {
      final place = Place.fromJson(json);
      expect(place.id, 'place-uuid-1234');
      expect(place.name, 'Chutes de la Lobé');
      expect(place.city, 'Kribi');
      expect(place.latitude, 2.8833);
      expect(place.longitude, 9.9000);
      expect(place.categoryId, 3);
    });

    test('sérialisation toJson', () {
      final place = Place.fromJson(json);
      final out = place.toJson();
      expect(out['name'], 'Chutes de la Lobé');
      expect(out['city'], 'Kribi');
      expect(out['latitude'], 2.8833);
    });
  });

  group('PostMedia Model', () {
    final now = DateTime.now();
    test('média image', () {
      final media = PostMedia.fromJson({
        'id': 'media-1',
        'post_id': 'post-1',
        'media_type': 'image',
        'url': 'https://example.com/img.jpg',
        'thumbnail_url': 'https://example.com/thumb.jpg',
        'width': 1600,
        'height': 1200,
        'sort_order': 0,
        'created_at': now.toIso8601String(),
      });

      expect(media.isImage, isTrue);
      expect(media.isVideo, isFalse);
      expect(media.url, 'https://example.com/img.jpg');
      expect(media.width, 1600);
    });

    test('média vidéo', () {
      final media = PostMedia.fromJson({
        'id': 'media-2',
        'post_id': 'post-1',
        'media_type': 'video',
        'url': 'https://example.com/video.mp4',
        'duration_seconds': 45,
        'file_size_bytes': 15000000,
        'sort_order': 1,
        'created_at': now.toIso8601String(),
      });

      expect(media.isVideo, isTrue);
      expect(media.isImage, isFalse);
      expect(media.durationSeconds, 45);
    });
  });

  group('Post Model', () {
    final now = DateTime.now();
    final json = {
      'id': 'post-uuid-999',
      'user_id': 'user-uuid-111',
      'place_id': 'place-uuid-1234',
      'place_name': 'Chutes de la Lobé',
      'title': 'Une merveille naturelle',
      'description': 'Unique au monde, une cascade qui se jette dans l\'océan.',
      'city': 'Kribi',
      'category_id': 3,
      'latitude': 2.8833,
      'longitude': 9.9000,
      'is_published': true,
      'views_count': 100,
      'likes_count': 25,
      'comments_count': 4,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'post_media': [
        {
          'id': 'm-1',
          'post_id': 'post-uuid-999',
          'media_type': 'image',
          'url': 'https://example.com/lobe.jpg',
          'sort_order': 0,
          'created_at': now.toIso8601String(),
        }
      ],
    };

    test('désérialisation JSON avec médias liés', () {
      final post = Post.fromJson(json);
      expect(post.id, 'post-uuid-999');
      expect(post.placeName, 'Chutes de la Lobé');
      expect(post.title, 'Une merveille naturelle');
      expect(post.likesCount, 25);
      expect(post.media.length, 1);
      expect(post.media.first.url, 'https://example.com/lobe.jpg');
    });

    test('toInsertJson génère les champs attendus par Supabase', () {
      final post = Post.fromJson(json);
      final insert = post.toInsertJson();
      expect(insert['place_name'], 'Chutes de la Lobé');
      expect(insert['title'], 'Une merveille naturelle');
      expect(insert['user_id'], 'user-uuid-111');
      expect(insert['is_published'], isTrue);
      expect(insert.containsKey('id'), isFalse); // ID auto-généré ou injecté
    });
  });

  group('ProcessedMedia formattedSize', () {
    test('affiche en Ko et Mo correctement', () {
      final dummyFile = File('dummy.jpg');
      final small = ProcessedMedia(
        file: dummyFile,
        mediaType: MediaType.image,
        fileSizeBytes: 450 * 1024, // 450 Ko
      );
      expect(small.formattedSize, '450.0 Ko');

      final large = ProcessedMedia(
        file: dummyFile,
        mediaType: MediaType.video,
        fileSizeBytes: (5.2 * 1024 * 1024).toInt(), // 5.2 Mo
      );
      expect(large.formattedSize, '5.2 Mo');
    });
  });
}
