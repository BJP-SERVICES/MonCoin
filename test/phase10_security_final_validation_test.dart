import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobi/core/config/app_config.dart';
import 'package:mobi/core/constants/app_strings.dart';
import 'package:mobi/core/router/route_names.dart';
import 'package:mobi/core/screens/splash_screen.dart';
import 'package:mobi/core/utils/validators.dart';
import 'package:mobi/features/profile/presentation/screens/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 10 : Sécurité, Identité MonCoin & Validation Globale', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('AppConfig n\'expose aucune clé service_role privée', () {
      expect(AppConfig.supabaseAnonKey.contains('service_role'), isFalse);
      expect(AppConfig.supabaseUrl.startsWith('https://'), isTrue);
      expect(AppConfig.appName, 'MonCoin');
    });

    test('Identité MonCoin & Crédits Made in Cameroun', () {
      expect(AppStrings.appName, 'MonCoin');
      expect(AppStrings.navTop, 'TOP MonCoin');
      expect(SettingsScreen.supportEmail, 'biyogmamj@gmail.com');
    });

    test('MobiValidators applique les règles de sécurité des mots de passe et pseudos', () {
      expect(MobiValidators.password('1234567'), isNotNull);
      expect(MobiValidators.password('MonCoin2026!'), isNull);
      expect(MobiValidators.email('invalide'), isNotNull);
      expect(MobiValidators.email('biyogmamj@gmail.com'), isNull);
      expect(MobiValidators.username('ab'), isNotNull);
      expect(MobiValidators.username('james_cm'), isNull);
    });

    testWidgets('SplashScreen MonCoin s\'affiche avec le logo, Lottie et redirige en ~3s', (tester) async {
      final router = GoRouter(
        initialLocation: RouteNames.splash,
        routes: [
          GoRoute(
            path: RouteNames.splash,
            builder: (_, __) => const SplashScreen(),
          ),
          GoRoute(
            path: RouteNames.home,
            builder: (_, __) => const Scaffold(body: Text('Accueil Visiteur')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('MonCoin'), findsOneWidget);
      expect(find.textContaining('BIYOGMAM JAMES PHILIPPE'), findsOneWidget);

      // Après ~3 secondes, redirection automatique vers l'accueil visiteur
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Accueil Visiteur'), findsOneWidget);
    });
  });
}
