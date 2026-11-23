import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobi/shared/models/user_profile.dart';
import 'package:mobi/shared/models/post.dart';
import 'package:mobi/features/home/presentation/providers/feed_notifier.dart';

void main() {
  group('Phase 1 - Statistiques et Modèle UserProfile', () {
    test('UserProfile inclut et sérialise postsCount correctement', () {
      final now = DateTime.now();
      final profile = UserProfile(
        id: 'user-p1-test',
        username: 'cindymobi',
        displayName: 'Cindy Mobi',
        postsCount: 15,
        followersCount: 42,
        followingCount: 18,
        createdAt: now,
        updatedAt: now,
      );

      expect(profile.postsCount, 15);
      expect(profile.followersCount, 42);
      expect(profile.followingCount, 18);

      final json = profile.toJson();
      expect(json['posts_count'], 15);

      final fromJsonProfile = UserProfile.fromJson(json);
      expect(fromJsonProfile.postsCount, 15);
      expect(fromJsonProfile.followersCount, 42);
      expect(fromJsonProfile.followingCount, 18);
    });

    test('UserProfile copyWith met à jour postsCount', () {
      final profile = UserProfile(
        id: 'user-p1-test',
        username: 'cindymobi',
        displayName: 'Cindy Mobi',
        postsCount: 5,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final updated = profile.copyWith(postsCount: 6);
      expect(updated.postsCount, 6);
      expect(profile.postsCount, 5);
    });
  });

  group('Phase 1 - Filtrage par ville et FeedState', () {
    test('FeedState copyWith avec clearCity=true efface la ville sélectionnée', () {
      const stateWithCity = FeedState(selectedCity: 'Douala');
      expect(stateWithCity.selectedCity, 'Douala');

      // Tentative standard avec null qui auparavant échouait
      final clearedState = stateWithCity.copyWith(clearCity: true);
      expect(clearedState.selectedCity, isNull);
    });

    test('FeedState copyWith conserve la ville si clearCity=false', () {
      const stateWithCity = FeedState(selectedCity: 'Yaoundé');
      final updatedState = stateWithCity.copyWith(isLoading: true);
      expect(updatedState.selectedCity, 'Yaoundé');
      expect(updatedState.isLoading, isTrue);
    });
  });

  group('Phase 1 - Synchronisation de l\'auteur dans le fil d\'actualité', () {
    test('FeedNotifier updateAuthorInfo met à jour les publications visibles', () {
      final container = ProviderContainer();
      final notifier = container.read(feedProvider.notifier);

      final initialAuthor = UserProfile(
        id: 'author-123',
        username: 'old_pseudo',
        displayName: 'Ancien Nom',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final testPost = Post(
        id: 'post-123',
        userId: 'author-123',
        placeName: 'Plage Kribi',
        title: 'Superbe après-midi',
        city: 'Kribi',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        author: initialAuthor,
      );

      // Injection d'état de test
      notifier.state = notifier.state.copyWith(posts: [testPost]);
      expect(notifier.state.posts.first.author?.username, 'old_pseudo');
      expect(notifier.state.posts.first.author?.displayName, 'Ancien Nom');

      // Mise à jour de l'auteur
      notifier.updateAuthorInfo(
        userId: 'author-123',
        displayName: 'Nouveau Nom',
        username: 'nouveau_pseudo',
      );

      expect(notifier.state.posts.first.author?.username, 'nouveau_pseudo');
      expect(notifier.state.posts.first.author?.displayName, 'Nouveau Nom');
    });
  });
}
