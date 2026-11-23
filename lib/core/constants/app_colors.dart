import 'package:flutter/material.dart';

/// Palette de couleurs officielle de MOBI – Move In Living
class AppColors {
  AppColors._();

  // === PRIMAIRE : Orange vif MOBI ===
  static const Color primary = Color(0xFFFF6B35);
  static const Color primaryDark = Color(0xFFE55A28);
  static const Color primaryLight = Color(0xFFFF8A5C);
  static const Color primarySurface = Color(0xFFFFF1EC);

  // === SECONDAIRE : Vert tropical ===
  static const Color secondary = Color(0xFF00C896);
  static const Color secondaryDark = Color(0xFF00A87E);
  static const Color secondaryLight = Color(0xFF33D4AC);
  static const Color secondarySurface = Color(0xFFE6FAF6);

  // === ACCENT & STATUTS ===
  static const Color accent = Color(0xFFFFB800);
  static const Color info = Color(0xFF2196F3);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA000);
  static const Color success = Color(0xFF43A047);

  // === NEUTRES ===
  static const Color neutral900 = Color(0xFF1A1A2E);
  static const Color neutral800 = Color(0xFF2D2D44);
  static const Color neutral700 = Color(0xFF3D3D5C);
  static const Color neutral600 = Color(0xFF5A5A7A);
  static const Color neutral500 = Color(0xFF7A7A9A);
  static const Color neutral400 = Color(0xFFA0A0C0);
  static const Color neutral300 = Color(0xFFC5C5DA);
  static const Color neutral200 = Color(0xFFE2E2EF);
  static const Color neutral100 = Color(0xFFF5F5FB);
  static const Color neutral50  = Color(0xFFFAFAFD);

  // === FOND & SURFACE (light) ===
  static const Color background    = Color(0xFFF8F8FC);
  static const Color surface       = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F0F8);
  static const Color cardBackground = Color(0xFFFFFFFF);

  // === FOND & SURFACE (dark) ===
  static const Color backgroundDark     = Color(0xFF0F0F1A);
  static const Color surfaceDark        = Color(0xFF1A1A2E);
  static const Color surfaceVariantDark = Color(0xFF252540);
  static const Color cardBackgroundDark = Color(0xFF1E1E35);

  // === TEXTES (light) ===
  static const Color textPrimary   = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF5A5A7A);
  static const Color textHint      = Color(0xFFA0A0C0);
  static const Color textDisabled  = Color(0xFFC5C5DA);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // === TEXTES (dark) ===
  static const Color textPrimaryDark   = Color(0xFFF0F0FF);
  static const Color textSecondaryDark = Color(0xFFA0A0C0);

  // === BORDURES ===
  static const Color border     = Color(0xFFE2E2EF);
  static const Color borderDark = Color(0xFF252540);
  static const Color divider     = Color(0xFFF0F0F8);
  static const Color dividerDark = Color(0xFF252540);

  // === INTERACTIONS SOCIALES ===
  static const Color like     = Color(0xFFE53935);
  static const Color comment  = Color(0xFF2196F3);
  static const Color share    = Color(0xFF00C896);
  static const Color favorite = Color(0xFFFFB800);

  // === BADGES ===
  static const Color badgeGold   = Color(0xFFFFD700);
  static const Color badgeSilver = Color(0xFFC0C0C0);
  static const Color badgeBronze = Color(0xFFCD7F32);

  // === GRADIENTS ===
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B35), Color(0xFFFF8A5C)],
  );

  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1A1A2E), Color(0xFF2D2D44)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, Color(0xCC1A1A2E)],
  );

  // === OMBRES ===
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x40FF6B35), blurRadius: 12, offset: Offset(0, 4)),
  ];
}
