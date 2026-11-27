import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobi/shared/models/post.dart';
import 'package:mobi/shared/models/post_media.dart';
import 'package:mobi/features/home/presentation/providers/feed_notifier.dart';
import 'package:mobi/features/moderation/data/services/admin_service.dart';
import 'package:mobi/features/moderation/presentation/providers/admin_notifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 9 : Suppression des publications & Synchronisation réactive', () {
    late ProviderContainer container;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    final now = DateTime.now();

    final testPost1 = Post(
      id: 'post-1',
      userId: 'user-123',
      placeId: 'place-abc',
      placeName: 'Chutes de la Lobé',
      city: 'Kribi',
      title: 'Magnifique vue sur les chutes',
      media: [
        PostMedia(
          id: 'media-1',
          postId: 'post-1',
          mediaType: MediaType.image,
          url: 'https://example.com/storage/v1/object/public/posts/user-123/post-1/photo.jpg',
          createdAt: now,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );

    final testPost2 = Post(
      id: 'post-2',
      userId: 'user-456',
      placeId: 'place-def',
      placeName: 'Mont Fébé',
      city: 'Yaoundé',
      title: 'Panorama sur la capitale',
      createdAt: now,
      updatedAt: now,
    );

    test('FeedNotifier.removePost supprime immédiatement une publication du fil', () {
      final notifier = container.read(feedProvider.notifier);

      // Injection de posts dans l'état
      notifier.state = FeedState(posts: [testPost1, testPost2]);
      expect(notifier.state.posts.length, 2);

      // Suppression locale du post 1
      notifier.removePost('post-1');

      // Vérification que le post 1 a disparu et que le post 2 reste intact
      expect(notifier.state.posts.length, 1);
      expect(notifier.state.posts.first.id, 'post-2');
    });

    test('FeedNotifier.removePost est idempotent si le post n\'existe pas', () {
      final notifier = container.read(feedProvider.notifier);
      notifier.state = FeedState(posts: [testPost1]);

      notifier.removePost('post-inconnu');
      expect(notifier.state.posts.length, 1);
      expect(notifier.state.posts.first.id, 'post-1');
    });

    test('AdminPostsNotifier gère la suppression d\'une publication', () async {
      final adminNotifier = container.read(adminPostsProvider.notifier);
      // Attendre que le chargement initial asynchrone se termine
      await Future.delayed(const Duration(milliseconds: 50));

      adminNotifier.state = AdminPostsState(posts: [testPost1, testPost2]);
      expect(adminNotifier.state.posts.length, 2);

      // Suppression de post-1
      await adminNotifier.deletePost('post-1');

      expect(adminNotifier.state.posts.length, 1);
      expect(adminNotifier.state.posts.first.id, 'post-2');
    });

    test('AdminService expose deletePost pour les administrateurs', () {
      expect(AdminService.instance.deletePost, isNotNull);
    });
  });
}
