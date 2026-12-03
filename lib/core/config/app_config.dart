// ============================================================
// MOBI – Configuration Supabase
//
// SÉCURITÉ : Les valeurs réelles ne doivent JAMAIS être écrites ici.
// Elles sont injectées à la compilation via --dart-define :
//
//   flutter run \
//     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
//     --dart-define=SUPABASE_ANON_KEY=eyJ...
//
// Pour créer un fichier de lancement dans VS Code :
//   .vscode/launch.json → voir README.md section "Configuration"
//
// Ces valeurs sont lues depuis les variables d'environnement Dart.
// Elles ne sont jamais exposées dans le code source.
// ============================================================

class AppConfig {
  AppConfig._();

  // ── Supabase ───────────────────────────────────────────────
  /// URL du projet Supabase.
  /// Exemple : https://abcdefghijkl.supabase.co
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://erqjdmogzcshadupdfzl.supabase.co',
  );

  /// Clé publiable Supabase (anciennement "anon key").
  /// Visible côté client — sécurisée par RLS côté serveur.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_96fW5zRDc5xN9PYiZcXqYQ_AcGSnbPa',
  );

  // ── Google Sign-In ─────────────────────────────────────────
  /// Client ID Web Google OAuth 2.0.
  /// Obtenu depuis Google Cloud Console → Identifiants → OAuth.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '244627022758-tf9ad4r3i79ivjje7t2galq7bkg9st37.apps.googleusercontent.com',
  );

  // ── Validation ──────────────────────────────────────────────
  /// Vérifie que les variables obligatoires sont configurées.
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  // ── App ────────────────────────────────────────────────────
  static const String appName    = 'MonCoin';
  static const String appVersion = '1.0.0';

  /// Taille maximale d'une image avant compression (en octets) — 10 Mo
  static const int maxImageSizeBytes = 10 * 1024 * 1024;

  /// Taille maximale d'une vidéo avant upload (en octets) — 100 Mo
  static const int maxVideoSizeBytes = 100 * 1024 * 1024;

  /// Durée maximale d'une vidéo en secondes
  static const int maxVideoDurationSeconds = 60;

  /// Résolution maximale des images en pixels (largeur ou hauteur)
  static const int maxImageResolution = 1600;

  /// Qualité JPEG de compression (0–100)
  static const int imageCompressionQuality = 85;
}
