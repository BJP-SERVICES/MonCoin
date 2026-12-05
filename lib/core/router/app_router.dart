import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'route_names.dart';
import '../screens/splash_screen.dart';
import '../screens/main_shell_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/explore/presentation/screens/explore_screen.dart';
import '../../features/explore/presentation/screens/place_detail_screen.dart';
import '../../features/publish/presentation/screens/publish_screen.dart';
import '../../features/top_mobi/presentation/screens/top_mobi_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/messaging/presentation/screens/conversations_screen.dart';
import '../../features/messaging/presentation/screens/chat_screen.dart';
import '../../features/messaging/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/moderation/presentation/screens/admin_dashboard_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/setup_profile_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';

class _RouterAuthRefreshNotifier extends ChangeNotifier {
  _RouterAuthRefreshNotifier(Ref ref) {
    ref.listen<MobiAuthStatus>(authStatusProvider, (_, __) {
      notifyListeners();
    });
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterAuthRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: RouteNames.splash,
    debugLogDiagnostics: false,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final uri = state.uri;

      // ── OAuth callback (PKCE ?code=... ou Implicit #access_token=...) ──
      // Avec HashUrlStrategy sur Web, #access_token=... devient matchedLocation !
      final fullUri = uri.toString();
      final fragment = uri.fragment;
      final isOAuthCallback = location.contains('access_token') ||
          location.contains('refresh_token') ||
          location.contains('token_type') ||
          location.contains('expires_in') ||
          location.contains('provider_token') ||
          location.contains('error_description') ||
          location.contains('callback') ||
          fullUri.contains('access_token=') ||
          fullUri.contains('refresh_token=') ||
          fullUri.contains('token_type=') ||
          fullUri.contains('code=') ||
          uri.queryParameters.containsKey('code') ||
          fragment.contains('access_token') ||
          fragment.contains('refresh_token') ||
          Uri.base.queryParameters.containsKey('code') ||
          Uri.base.fragment.contains('access_token');

      if (location.isEmpty ||
          location == '/' ||
          location == '/index.html' ||
          (isOAuthCallback && location != RouteNames.splash) ||
          (state.error != null &&
              (isOAuthCallback ||
                  ref.read(authStatusProvider) == MobiAuthStatus.loading))) {
        return RouteNames.splash;
      }

      // ── Splash : toujours accessible ──────────────────────────
      if (location == RouteNames.splash) return null;

      final authStatus = ref.read(authStatusProvider);

      // ── En cours de chargement : ne pas bloquer la navigation ─────────────
      if (authStatus == MobiAuthStatus.loading) return null;

      // ── Profil à configurer ───────────────────────────────────
      if (authStatus == MobiAuthStatus.needsSetup) {
        if (location == RouteNames.setupProfile) return null;
        return RouteNames.setupProfile;
      }

      // ── Authentifié : ne pas rester sur les écrans auth ───────
      if (authStatus == MobiAuthStatus.authenticated) {
        if (location == RouteNames.signIn ||
            location == RouteNames.signUp ||
            location == RouteNames.setupProfile) {
          return RouteNames.home;
        }
      }

      return null;
    },
    routes: [
      // ── Racine & Splash ───────────────────────────────────────
      GoRoute(
        path: '/',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.splash,
        builder: (_, __) => const SplashScreen(),
      ),

      // ── Auth ──────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.signIn,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const SignInScreen(),
          transitionsBuilder: _slideUpTransition,
        ),
      ),
      GoRoute(
        path: RouteNames.signUp,
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const SignUpScreen(),
          transitionsBuilder: _slideUpTransition,
        ),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.setupProfile,
        builder: (_, __) => const SetupProfileScreen(),
      ),

      // ── Messagerie & Notifications ────────────────────────────
      GoRoute(
        path: RouteNames.conversations,
        builder: (_, __) => const ConversationsScreen(),
      ),
      GoRoute(
        path: RouteNames.chat,
        builder: (context, state) => ChatScreen(
          conversationId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.admin,
        builder: (_, __) => const AdminDashboardScreen(),
      ),

      // ── Shell (5 onglets) ─────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainShellScreen(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.home,
              builder: (_, __) => const HomeScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.explore,
              builder: (_, __) => const ExploreScreen(),
              routes: [
                GoRoute(
                  path: 'place/:id',
                  builder: (context, state) => PlaceDetailScreen(
                    placeId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.publish,
              builder: (_, __) => const PublishScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.topMobi,
              builder: (_, __) => const TopMobiScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: RouteNames.profile,
              builder: (_, __) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
    ],

    // ── Page d'erreur (avec protection OAuth callback) ────────
    errorBuilder: (context, state) {
      final errUri = state.uri.toString();
      final baseUri = Uri.base.toString();
      final isAuthLoading = ref.read(authStatusProvider) == MobiAuthStatus.loading;
      if (isAuthLoading ||
          errUri.isEmpty ||
          errUri == '/' ||
          errUri == '/index.html' ||
          errUri.contains('access_token') ||
          errUri.contains('refresh_token') ||
          errUri.contains('token_type') ||
          errUri.contains('expires_in') ||
          errUri.contains('provider_token') ||
          errUri.contains('code=') ||
          errUri.contains('callback') ||
          errUri.contains('error_description') ||
          baseUri.contains('access_token') ||
          baseUri.contains('code=')) {
        return const SplashScreen();
      }
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Page introuvable',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go(RouteNames.home),
                child: const Text("Retour à l'accueil"),
              ),
            ],
          ),
        ),
      );
    },
  );
});

// ── Transitions personnalisées ─────────────────────────────────────
Widget _slideUpTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
    child: child,
  );
}
