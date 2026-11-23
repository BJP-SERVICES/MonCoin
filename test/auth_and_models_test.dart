import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/core/utils/validators.dart';
import 'package:mobi/shared/models/user_profile.dart';
import 'package:mobi/shared/models/app_category.dart';

void main() {
  group('MobiValidators', () {
    test('email valide et invalide', () {
      expect(MobiValidators.email('test@example.com'), isNull);
      expect(MobiValidators.email('invalid-email'), isNotNull);
      expect(MobiValidators.email(''), isNotNull);
      expect(MobiValidators.email(null), isNotNull);
    });

    test('password longueur min 8', () {
      expect(MobiValidators.password('12345678'), isNull);
      expect(MobiValidators.password('1234567'), isNotNull);
      expect(MobiValidators.password(''), isNotNull);
      expect(MobiValidators.password(null), isNotNull);
    });

    test('confirmPassword validation', () {
      final validator = MobiValidators.confirmPassword('secret123');
      expect(validator('secret123'), isNull);
      expect(validator('different'), isNotNull);
      expect(validator(''), isNotNull);
    });

    test('username regex et longueur', () {
      expect(MobiValidators.username('jean_dupont'), isNull);
      expect(MobiValidators.username('mobi_123'), isNull);
      expect(MobiValidators.username('ab'), isNotNull); // < 3
      expect(MobiValidators.username('jean-dupont'), isNotNull); // tiret non autorisé
      expect(MobiValidators.username('jean dupont'), isNotNull); // espace non autorisé
      expect(MobiValidators.username(null), isNotNull);
    });

    test('displayName validation', () {
      expect(MobiValidators.displayName('Jean Dupont'), isNull);
      expect(MobiValidators.displayName('J'), isNotNull); // < 2
      expect(MobiValidators.displayName(''), isNotNull);
    });
  });

  group('UserProfile Model', () {
    final now = DateTime.now();
    final json = {
      'id': '123e4567-e89b-12d3-a456-426614174000',
      'username': 'mobi_explorer',
      'display_name': 'Explorer Cameroun',
      'bio': 'Passionné de voyages au Cameroun',
      'avatar_url': 'https://example.com/avatar.jpg',
      'city': 'Douala',
      'country': 'CM',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
      'is_active': true,
      'is_verified': true,
      'role': 'member',
      'followers_count': 12,
      'following_count': 8,
    };

    test('désérialisation JSON correcte', () {
      final profile = UserProfile.fromJson(json);
      expect(profile.id, '123e4567-e89b-12d3-a456-426614174000');
      expect(profile.username, 'mobi_explorer');
      expect(profile.displayName, 'Explorer Cameroun');
      expect(profile.city, 'Douala');
      expect(profile.followersCount, 12);
      expect(profile.followingCount, 8);
      expect(profile.isSetupComplete, isTrue);
    });

    test('isSetupComplete retourne faux si username par défaut temporaire', () {
      final tempProfile = UserProfile.fromJson({
        ...json,
        'username': 'mobi_abc12345',
      });
      expect(tempProfile.isSetupComplete, isFalse);
    });

    test('toUpdateJson inclut uniquement les champs modifiables', () {
      final profile = UserProfile.fromJson(json);
      final updateJson = profile.toUpdateJson();
      expect(updateJson['username'], 'mobi_explorer');
      expect(updateJson['display_name'], 'Explorer Cameroun');
      expect(updateJson['city'], 'Douala');
      expect(updateJson.containsKey('id'), isFalse);
    });
  });

  group('AppCategory Model', () {
    test('désérialisation JSON correcte', () {
      final cat = AppCategory.fromJson({
        'id': 1,
        'slug': 'restaurant',
        'name_fr': 'Restaurant',
        'icon': '🍽️',
        'color_hex': '#FF6B35',
        'sort_order': 1,
        'is_active': true,
      });
      expect(cat.id, 1);
      expect(cat.slug, 'restaurant');
      expect(cat.nameFr, 'Restaurant');
      expect(cat.icon, '🍽️');
    });
  });
}
