import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../router/route_names.dart';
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
        decoration: const BoxDecoration(gradient: AppColors.splashGradient),
        child: Center(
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
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, AppColors.primaryLight],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.4),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'M',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 56,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'MOBI',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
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
                    fontWeight: FontWeight.w300,
                    color: Colors.white70,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 60),
              // Indicateur de chargement discret
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
