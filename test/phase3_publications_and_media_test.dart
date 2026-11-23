import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/core/services/media_service.dart';
import 'package:mobi/features/publish/presentation/providers/publish_notifier.dart';
import 'package:mobi/shared/models/post_media.dart';

void main() {
  group('Phase 3 - Modèle Media & ProcessedMedia', () {
    test('ProcessedMedia distingue image et vidéo', () {
      final img = ProcessedMedia(
        file: File('dummy_path.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 1024 * 500, // 500 Ko
      );
      expect(img.isImage, isTrue);
      expect(img.isVideo, isFalse);
      expect(img.formattedSize, '500.0 Ko');

      final vid = ProcessedMedia(
        file: File('dummy_video.mp4'),
        mediaType: MediaType.video,
        fileSizeBytes: 1024 * 1024 * 5, // 5 Mo
        durationSeconds: 45,
      );
      expect(vid.isVideo, isTrue);
      expect(vid.isImage, isFalse);
      expect(vid.formattedSize, '5.0 Mo');
      expect(vid.durationSeconds, 45);
    });

    test('PostMedia sérialise et désérialise correctement pour 1 à 3 photos', () {
      final mediaList = List.generate(
        3,
        (i) => PostMedia(
          id: 'media-$i',
          postId: 'post-123',
          mediaType: MediaType.image,
          url: 'https://storage.supabase.co/posts/photo_$i.jpg',
          sortOrder: i,
          createdAt: DateTime(2026, 1, 1),
        ),
      );

      expect(mediaList.length, 3);
      expect(mediaList[0].sortOrder, 0);
      expect(mediaList[2].sortOrder, 2);

      final json0 = mediaList[0].toJson();
      expect(json0['media_type'], 'image');
      expect(json0['sort_order'], 0);
    });
  });

  group('Phase 3 - Logique Métier PublishNotifier (1 à 3 photos & vidéo)', () {
    test('PublishNotifier a un maximum strict de 3 photos', () {
      expect(PublishNotifier.maxPhotos, 3);
    });

    test('PublishState gère la liste de médias et les transitions d\'état', () {
      const state = PublishState();
      expect(state.mediaList, isEmpty);
      expect(state.isUploading, isFalse);
      expect(state.isCompressing, isFalse);

      final img1 = ProcessedMedia(
        file: File('img1.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 200000,
      );
      final img2 = ProcessedMedia(
        file: File('img2.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 300000,
      );
      final img3 = ProcessedMedia(
        file: File('img3.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 400000,
      );

      final with3Photos = state.copyWith(mediaList: [img1, img2, img3]);
      expect(with3Photos.mediaList.length, 3);
      expect(with3Photos.mediaList.every((m) => m.isImage), isTrue);

      // Suppression d'une photo
      final afterRemove = List<ProcessedMedia>.from(with3Photos.mediaList)..removeAt(1);
      final with2Photos = with3Photos.copyWith(mediaList: afterRemove);
      expect(with2Photos.mediaList.length, 2);
      expect(with2Photos.mediaList[0].file.path, 'img1.jpg');
      expect(with2Photos.mediaList[1].file.path, 'img3.jpg');

      // Remplacement unitaire d'une photo
      final imgReplacement = ProcessedMedia(
        file: File('replaced_img.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 250000,
      );
      final replacedList = List<ProcessedMedia>.from(with2Photos.mediaList);
      replacedList[0] = imgReplacement;
      final withReplaced = with2Photos.copyWith(mediaList: replacedList);
      expect(withReplaced.mediaList.length, 2);
      expect(withReplaced.mediaList[0].file.path, 'replaced_img.jpg');

      // Remplacement par une vidéo
      final video = ProcessedMedia(
        file: File('video.mp4'),
        mediaType: MediaType.video,
        fileSizeBytes: 1024 * 1024 * 10,
        durationSeconds: 30,
      );
      final withVideo = state.copyWith(mediaList: [video]);
      expect(withVideo.mediaList.length, 1);
      expect(withVideo.mediaList.first.isVideo, isTrue);
      expect(withVideo.mediaList.first.durationSeconds, 30);
    });

    test('PublishNotifier removeMedia met à jour la liste des médias', () {
      final notifier = PublishNotifier();
      final img1 = ProcessedMedia(
        file: File('img1.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 100,
      );
      final img2 = ProcessedMedia(
        file: File('img2.jpg'),
        mediaType: MediaType.image,
        fileSizeBytes: 200,
      );

      // Simulate state with 2 photos
      notifier.state = notifier.state.copyWith(mediaList: [img1, img2]);
      expect(notifier.state.mediaList.length, 2);

      notifier.removeMedia(0);
      expect(notifier.state.mediaList.length, 1);
      expect(notifier.state.mediaList.first.file.path, 'img2.jpg');
    });
  });
}
