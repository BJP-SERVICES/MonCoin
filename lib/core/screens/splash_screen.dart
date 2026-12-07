import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../router/route_names.dart';
import '../widgets/mobi_logo.dart';
import 'onboarding_screen.dart';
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
  bool _minAnimationDone = false;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
        duration: const Duration(milliseconds: 700), vsync: this);
    _textCtrl = AnimationController(
        duration: const Duration(milliseconds: 500), vsync: this);

    _scale = Tween<double>(begin: 0.65, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.6)));
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _textCtrl, curve: Curves.easeIn));
    _textSlide = Tween<Offset>(
            begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));

    _startAnimation();
  }

  Future<void> _startAnimation() async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    _textCtrl.forward();

    // Animation de ~2.5s puis redirection automatique
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    _minAnimationDone = true;
    _navigate();

    // Sécurité stricte 3.0s max : entrée directe en mode visiteur si encore sur le splash
    await Future.delayed(const Duration(milliseconds: 600));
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

  Future<void> _doNavigate(MobiAuthStatus status) async {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    final oauthError = Uri.base.queryParameters['error_description'] ??
        (Uri.base.fragment.contains('error_description=')
            ? Uri.decodeComponent(
                Uri.base.fragment.split('error_description=').last.split('&').first,
              )
            : null);

    bool showOnboarding = false;
    if (status != MobiAuthStatus.needsSetup &&
        (oauthError == null || oauthError.isEmpty)) {
      try {
        final prefs = await SharedPreferences.getInstance();
        showOnboarding = !(prefs.getBool(kOnboardingSeenKey) ?? false);
      } catch (_) {}
    }

    if (!mounted) return;

    switch (status) {
      case MobiAuthStatus.authenticated:
        context.go(showOnboarding ? RouteNames.onboarding : RouteNames.home);
      case MobiAuthStatus.needsSetup:
        context.go(RouteNames.setupProfile);
      case MobiAuthStatus.suspended:
      case MobiAuthStatus.banned:
      case MobiAuthStatus.visitor:
      case MobiAuthStatus.loading:
        context.go(showOnboarding ? RouteNames.onboarding : RouteNames.home);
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
      if (_minAnimationDone && status != MobiAuthStatus.loading && !_hasNavigated) {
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
