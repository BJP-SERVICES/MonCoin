// Tests Phase 1 — MOBI (Move In Living)
// On teste les widgets statiques sans timers pour éviter les problèmes FakeAsync.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobi/core/constants/app_strings.dart';
import 'package:mobi/core/theme/app_theme.dart';
import 'package:mobi/core/widgets/mobi_button.dart';
import 'package:mobi/core/widgets/mobi_empty_state.dart';
import 'package:mobi/features/profile/presentation/screens/settings_screen.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('MobiButton', () {
    testWidgets('affiche le label correctement', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(MobiButton(label: 'Connexion', onPressed: () {})),
      );
      expect(find.text('Connexion'), findsOneWidget);
    });

    testWidgets('appelle onPressed au tap', (WidgetTester tester) async {
      var pressed = false;
      await tester.pumpWidget(
        _wrap(MobiButton(label: 'Test', onPressed: () => pressed = true)),
      );
      await tester.tap(find.text('Test'));
      await tester.pump();
      expect(pressed, isTrue);
    });

    testWidgets('affiche un indicateur de chargement quand isLoading=true',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(MobiButton(label: 'Test', onPressed: () {}, isLoading: true)),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('MobiEmptyState', () {
    testWidgets('affiche le titre et le sous-titre', (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(const MobiEmptyState(
          icon: Icons.search_off_rounded,
          title: 'Aucun résultat',
          subtitle: 'Essayez une autre recherche.',
        )),
      );
      expect(find.text('Aucun résultat'), findsOneWidget);
      expect(find.text('Essayez une autre recherche.'), findsOneWidget);
    });

    testWidgets('affiche le bouton d\'action si fourni',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrap(MobiEmptyState(
          icon: Icons.add_circle_outline_rounded,
          title: 'Vide',
          subtitle: 'Ajoutez un élément.',
          actionLabel: 'Ajouter',
          onAction: () {},
        )),
      );
      expect(find.text('Ajouter'), findsOneWidget);
    });
  });

  group('AppStrings', () {
    test('le nom de l\'application est MonCoin', () {
      expect(AppStrings.appName, 'MonCoin');
    });

    test('la devise est en FCFA', () {
      expect(AppStrings.currency, 'FCFA');
    });
  });

  group('SettingsScreen', () {
    testWidgets('affiche les paramètres et les coordonnées de l\'équipe MOBI', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SettingsScreen(),
          ),
        ),
      );

      // Titre AppBar
      expect(find.text('Paramètres & À propos'), findsOneWidget);

      // Contact WhatsApp et Email de l'équipe MOBI
      expect(find.text('WhatsApp Support'), findsOneWidget);
      expect(find.text(SettingsScreen.supportEmail), findsOneWidget);
      expect(find.text(SettingsScreen.supportPhoneDisplay), findsWidgets);

      // À propos de MonCoin & crédits Made in Cameroun
      expect(find.text('MonCoin'), findsOneWidget);
      expect(find.textContaining('BIYOGMAM JAMES PHILIPPE'), findsOneWidget);
    });
  });
}
