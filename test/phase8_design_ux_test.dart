import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobi/core/constants/app_colors.dart';
import 'package:mobi/core/theme/app_theme.dart';
import 'package:mobi/core/widgets/mobi_logo.dart';
import 'package:mobi/core/widgets/mobi_app_bar.dart';
import 'package:mobi/core/widgets/offline_banner_widget.dart';
import 'package:mobi/core/services/connectivity_service.dart';

void main() {
  group('Phase 8 - Refonte intégrale du Thème Sombre', () {
    test('AppTheme.darkTheme est configuré en Brightness.dark avec fond Midnight/OLED', () {
      final dark = AppTheme.darkTheme;

      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, AppColors.backgroundDark);
      expect(dark.colorScheme.brightness, Brightness.dark);
      expect(dark.colorScheme.surface, AppColors.surfaceDark);
      expect(dark.colorScheme.primary, AppColors.primary);

      // AppBar sombre
      expect(dark.appBarTheme.backgroundColor, AppColors.backgroundDark);
      expect(dark.appBarTheme.foregroundColor, AppColors.textPrimaryDark);

      // Cartes sombres
      expect(dark.cardTheme.color, AppColors.cardBackgroundDark);

      // Boîtes de dialogue sombres
      expect(dark.dialogTheme.backgroundColor, AppColors.surfaceDark);

      // BottomSheet sombre
      expect(dark.bottomSheetTheme.backgroundColor, AppColors.surfaceDark);

      // Inputs sombres
      expect(dark.inputDecorationTheme.fillColor, AppColors.surfaceVariantDark);

      // Typographie adaptée au contraste sombre
      expect(dark.textTheme.bodyMedium?.color, AppColors.textPrimaryDark);
      expect(dark.textTheme.titleLarge?.color, AppColors.textPrimaryDark);
    });

    test('AppTheme.lightTheme conserve son identité lumineuse intacte', () {
      final light = AppTheme.lightTheme;

      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, AppColors.background);
      expect(light.colorScheme.brightness, Brightness.light);
      expect(light.colorScheme.surface, AppColors.surface);
      expect(light.cardTheme.color, AppColors.cardBackground);
    });
  });

  group('Phase 8 - Logo Haute Définition Net (MobiLogo)', () {
    testWidgets('MobiLogo.mark s\'affiche net sans erreur', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MobiLogo.mark(size: 48),
            ),
          ),
        ),
      );

      expect(find.byType(MobiLogo), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('MobiLogo.horizontal affiche le logotype MOBI et son sous-titre', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MobiLogo.horizontal(size: 36, showSubtitle: true),
            ),
          ),
        ),
      );

      expect(find.byType(MobiLogo), findsOneWidget);
      expect(find.text('MonCoin'), findsOneWidget);
      expect(find.text('MADE IN CAMEROUN 🇨🇲'), findsOneWidget);
    });

    testWidgets('MobiAppBar.withLogo intègre MobiLogo horizontal', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: MobiAppBar.withLogo(),
          ),
        ),
      );

      expect(find.byType(MobiLogo), findsOneWidget);
      expect(find.text('MonCoin'), findsOneWidget);
    });

    testWidgets('MobiLogo.splash s\'affiche avec ses proportions d\'accueil', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MobiLogo.splash(size: 96),
            ),
          ),
        ),
      );

      expect(find.byType(MobiLogo), findsOneWidget);
    });
  });

  group('Phase 8 - Indicateur Hors-Ligne Discret Non Bloquant', () {
    testWidgets('OfflineBannerWidget affiche la pilule discrète quand hors-ligne', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            // Simule un état hors connexion
            connectivityStreamProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Text('Contenu principal'),
                  OfflineBannerWidget(),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Vérifie la présence du texte discret
      expect(find.text('Mode hors-ligne • Données en cache'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);

      // Vérifie que l'interaction n'est pas bloquée (IgnorePointer sur OfflineBannerWidget)
      final bannerFinder = find.byType(OfflineBannerWidget);
      final ignorePointerFinder = find.descendant(of: bannerFinder, matching: find.byType(IgnorePointer));
      final ignorePointer = tester.widget<IgnorePointer>(ignorePointerFinder.first);
      expect(ignorePointer.ignoring, isTrue);
    });
  });
}
