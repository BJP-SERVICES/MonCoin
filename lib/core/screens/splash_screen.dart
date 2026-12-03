import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../router/route_names.dart';
import '../widgets/mobi_logo.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';

/// Écran de démarrage MOBI avec vérification réelle de la session Supabase.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late Animation<double> _scale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this);
    _textCtrl = AnimationController(
        duration: const Duration(milliseconds: 600), vsync: this);

    _scale = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)));
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn));
    _textSlide = Tween<Offset>(
            begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));

    _startAnimation();
  }

  Future<void> _startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _textCtrl.forward();
    // Attendre que l'authProvider ait résolu la session
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    _navigate();

    // Sécurité absolue : si après 1.5s supplémentaire (3.7s au total) l'écran n'a toujours pas quitté
    // le splash (ex : latence réseau Supabase ou absence de connexion), forcer l'entrée en mode visiteur.
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    if (!_hasNavigated) {
      _doNavigate(MobiAuthStatus.visitor);
    }
  }

  void _navigate() {
    if (_hasNavigated) return;
    final authStatus = ref.read(authStatusProvider);
    // Si encore en chargement, attendre (le listener dans build() prendra le relais)
    if (authStatus == MobiAuthStatus.loading) return;
    _doNavigate(authStatus);
  }

  void _doNavigate(MobiAuthStatus status) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final oauthError = Uri.base.queryParameters['error_description'] ??
        (Uri.base.fragment.contains('error_description=')
            ? Uri.decodeComponent(
                Uri.base.fragment.split('error_description=').last.split('&').first,
              )
            : null);

    switch (status) {
      case MobiAuthStatus.authenticated:
        context.go(RouteNames.home);
      case MobiAuthStatus.needsSetup:
        context.go(RouteNames.setupProfile);
      case MobiAuthStatus.suspended:
      case MobiAuthStatus.banned:
      case MobiAuthStatus.visitor:
      case MobiAuthStatus.loading:
        context.go(RouteNames.home);
        if (oauthError != null && oauthError.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final messenger = ScaffoldMessenger.maybeOf(context);
            messenger?.showSnackBar(
              SnackBar(
                content: Text('Erreur de connexion Google : $oauthError'),
                backgroundColor: AppColors.error,
                duration: const Duration(seconds: 6),
              ),
            );
          });
        }
    }
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Réagir aux changements d'état d'auth (si l'animation finit avant que
    // la session soit résolue, le listener navigue dès que c'est prêt)
    ref.listen(authStatusProvider, (_, status) {
      if (status != MobiAuthStatus.loading && !_hasNavigated) {
        // S'assurer que l'animation minimale est passée (1.5s)
        _doNavigate(status);
      }
    });

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1A2E),
              Color(0xFF141422),
              Color(0xFF0F0F1A),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Lueur douce orange en arrière-plan
              Center(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.22),
                        AppColors.accent.withValues(alpha: 0.06),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _logoCtrl,
                      builder: (_, child) => Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(scale: _scale.value, child: child),
                      ),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 210,
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Lottie.asset(
                                  'assets/animations/moncoin_splash.json',
                                  width: 210,
                                  height: 210,
                                  fit: BoxFit.contain,
                                ),
                                const MobiLogo.splash(size: 104),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'MonCoin',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 2.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    AnimatedBuilder(
                      animation: _textCtrl,
                      builder: (_, child) => FadeTransition(
                        opacity: _textOpacity,
                        child: SlideTransition(position: _textSlide, child: child),
                      ),
                      child: const Text(
                        AppStrings.appTagline,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Colors.white70,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 44),
                    // Indicateur de chargement discret
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 18,
                left: 16,
                right: 16,
                child: Text(
                  'Made in Cameroun 🇨🇲 • BIYOGMAM JAMES PHILIPPE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
