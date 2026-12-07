/// Noms des routes MOBI
class RouteNames {
  RouteNames._();

  // === RACINE ===
  static const String splash     = '/splash';
  static const String onboarding = '/onboarding';

  // === AUTH ===
  static const String signIn        = '/auth/signin';
  static const String signUp        = '/auth/signup';
  static const String forgotPassword = '/auth/forgot-password';
  static const String setupProfile  = '/auth/setup-profile';

  // === SHELL (5 onglets) ===
  static const String home    = '/home';
  static const String explore = '/explore';
  static const String publish = '/publish';
  static const String topMobi = '/top';
  static const String profile = '/profile';

  // === DETAILS ===
  static const String placeDetail = '/explore/place/:id';

  // === MESSAGERIE & NOTIFICATIONS ===
  static const String conversations = '/messages';
  static const String chat          = '/messages/:id';
  static const String notifications = '/notifications';

  // === PARAMÈTRES & À PROPOS ===
  static const String settings = '/settings';

  // === MODÉRATION & ADMINISTRATION (Phase 8) ===
  static const String admin = '/admin';

  // === HELPERS ===
  static String postDetailPath(String postId) => '/home/post/$postId';
  static String placeDetailPath(String placeId) => '/explore/place/$placeId';
  static String chatPath(String conversationId) => '/messages/$conversationId';
  static String userProfilePath(String userId) => '/profile/user/$userId';
}
