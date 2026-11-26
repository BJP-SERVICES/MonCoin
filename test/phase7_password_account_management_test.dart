import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobi/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mobi/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobi/features/auth/presentation/providers/auth_notifier.dart';
import 'package:mobi/features/profile/presentation/screens/settings_screen.dart';
import 'package:mobi/core/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 7 : Mot de passe oublié (Workflow 3 étapes sécurisé)', () {
    testWidgets('ForgotPasswordScreen affiche initialement l\'étape 1 de saisie d\'email', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ForgotPasswordScreen(),
          ),
        ),
      );

      // Vérifie les éléments de l'étape 1
      expect(find.text('Réinitialiser le mot de passe'), findsWidgets);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('Envoyer le code de vérification'), findsOneWidget);
      expect(find.byIcon(Icons.lock_reset_rounded), findsOneWidget);
      expect(find.textContaining('Si vous vous connectez avec Google'), findsOneWidget);
    });

    testWidgets('Validation d\'e-mail invalide bloque l\'envoi du code', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ForgotPasswordScreen(),
          ),
        ),
      );

      // Cliquer sans rien saisir
      await tester.tap(find.text('Envoyer le code de vérification'));
      await tester.pumpAndSettle();

      // Erreur de validation attendue
      expect(find.text('Ce champ est obligatoire.'), findsOneWidget);

      // Saisir un e-mail au format incorrect
      await tester.enterText(find.byType(TextFormField), 'invalide-email');
      await tester.tap(find.text('Envoyer le code de vérification'));
      await tester.pumpAndSettle();

      expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
    });
  });

  group('Phase 7 : Paramètres du compte & Changement de mot de passe', () {
    testWidgets('SettingsScreen affiche la section Compte & Sécurité pour les visiteurs', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authStatusProvider.overrideWithValue(MobiAuthStatus.visitor),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('COMPTE & SÉCURITÉ'), findsOneWidget);
      expect(find.text('Se connecter / S\'inscrire'), findsOneWidget);
      expect(find.text('PRÉFÉRENCES DE L\'APPLICATION'), findsOneWidget);
      expect(find.text('CONTACTER L\'ÉQUIPE MOBI'), findsOneWidget);
      expect(find.text('À PROPOS DE MOBI'), findsOneWidget);
    });

    testWidgets('SettingsScreen affiche les options Modifier le mot de passe et Déconnexion pour les membres connectés', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authStatusProvider.overrideWithValue(MobiAuthStatus.authenticated),
          ],
          child: const MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('COMPTE & SÉCURITÉ'), findsOneWidget);
      expect(find.text('Modifier le mot de passe'), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
    });
  });
}
