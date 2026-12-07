import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../router/route_names.dart';
import '../widgets/mobi_logo.dart';
import '../widgets/responsive_container.dart';

/// Clé SharedPreferences mémorisant que le tutoriel d'accueil a été vu.
const String kOnboardingSeenKey = 'moncoin_onboarding_seen_v1';

class _OnboardingStep {
  final String title;
  final String subtitle;
  final String voiceScript;
  final IconData icon;
  final IconData secondaryIcon;
  final Color accentColor;
  final List<String> highlights;
  final double pitch;

  const _OnboardingStep({
    required this.title,
    required this.subtitle,
    required this.voiceScript,
    required this.icon,
    required this.secondaryIcon,
    required this.accentColor,
    required this.highlights,
    this.pitch = 1.0,
  });
}

/// Tutoriel d'accueil interactif MonCoin avec narration vocale en français.
class OnboardingScreen extends StatefulWidget {
  final bool fromSettings;

  const OnboardingScreen({super.key, this.fromSettings = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  final FlutterTts _tts = FlutterTts();
  late AnimationController _pulseCtrl;

  int _currentPage = 0;
  bool _voiceEnabled = true;
  bool _isSpeaking = false;
  List<Map<dynamic, dynamic>> _frVoices = [];

  static const List<_OnboardingStep> _steps = [
    _OnboardingStep(
      title: 'Bienvenue sur MonCoin 🇨🇲',
      subtitle:
          'Découvrez les meilleurs restaurants, plages, hôtels et loisirs du Cameroun partagés par la communauté.',
      voiceScript:
          'Bienvenue sur MonCoin ! Découvrez facilement les meilleurs coins du Cameroun : restaurants, plages, hôtels et lieux de détente partagés près de chez vous.',
      icon: Icons.explore_rounded,
      secondaryIcon: Icons.star_rounded,
      accentColor: AppColors.primary,
      highlights: [
        'Lieux authentiques partout au Cameroun',
        'Classement TOP MonCoin des coups de cœur',
      ],
      pitch: 1.05,
    ),
    _OnboardingStep(
      title: 'Voir la localisation exacte 📍',
      subtitle:
          'Appuyez sur le badge du lieu sur n\'importe quelle publication ou ouvrez l\'onglet Explorer pour afficher la carte et l\'itinéraire.',
      voiceScript:
          'Pour voir la localisation d\'un endroit, appuyez simplement sur le nom du lieu sur une publication, ou ouvrez l\'onglet Explorer pour consulter la carte et lancer l\'itinéraire.',
      icon: Icons.location_on_rounded,
      secondaryIcon: Icons.map_rounded,
      accentColor: AppColors.secondary,
      highlights: [
        'Badge lieu cliquable sur chaque publication',
        'Carte interactive & itinéraire GPS direct',
      ],
      pitch: 0.94,
    ),
    _OnboardingStep(
      title: 'Publier vos découvertes 📸',
      subtitle:
          'Allez dans Publier (+), ajoutez vos photos ou vidéos, puis utilisez votre GPS ou la carte interactive pour placer le lieu.',
      voiceScript:
          'Pour faire une publication, appuyez sur le bouton Publier au centre. Ajoutez vos photos ou vidéos, puis indiquez le lieu avec votre GPS ou directement sur la carte.',
      icon: Icons.add_a_photo_rounded,
      secondaryIcon: Icons.videocam_rounded,
      accentColor: Color(0xFF7C3AED),
      highlights: [
        'Photos & vidéos haute qualité',
        'Position GPS automatique ou sur la carte',
      ],
      pitch: 1.05,
    ),
    _OnboardingStep(
      title: 'Suivre & discuter en direct 🤝',
      subtitle:
          'Abonnez-vous aux membres avec le bouton Suivre, recevez leurs nouvelles publications et échangez par messages privés.',
      voiceScript:
          'Enfin, appuyez sur Suivre pour ne rien manquer des publications de vos créateurs préférés, et discutez avec eux directement par messagerie privée. Bonne découverte !',
      icon: Icons.chat_bubble_rounded,
      secondaryIcon: Icons.person_add_alt_1_rounded,
      accentColor: AppColors.accent,
      highlights: [
        'Notifications en temps réel des abonnements',
        'Messagerie privée directe entre membres',
      ],
      pitch: 0.96,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('fr-FR');
      await _tts.setSpeechRate(0.95);
      await _tts.setVolume(1.0);
      _tts.setStartHandler(() {
        if (mounted) setState(() => _isSpeaking = true);
      });
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _isSpeaking = false);
      });

      try {
        final rawVoices = await _tts.getVoices;
        if (rawVoices is List) {
          _frVoices = rawVoices
              .whereType<Map>()
              .where((v) =>
                  (v['locale']?.toString().toLowerCase().startsWith('fr') ?? false))
              .toList();
        }
      } catch (_) {}

      if (mounted && _voiceEnabled) {
        _speakCurrentStep();
      }
    } catch (_) {}
  }

  Future<void> _speakCurrentStep() async {
    if (!_voiceEnabled) return;
    final step = _steps[_currentPage];
    try {
      await _tts.stop();
      // Alterner agréablement les voix françaises si plusieurs sont disponibles
      if (_frVoices.length >= 2) {
        final v = _frVoices[_currentPage % _frVoices.length];
        final name = v['name']?.toString();
        final locale = v['locale']?.toString();
        if (name != null && locale != null) {
          await _tts.setVoice({'name': name, 'locale': locale});
        }
      }
      await _tts.setPitch(step.pitch);
      await _tts.speak(step.voiceScript);
    } catch (_) {}
  }

  Future<void> _toggleVoice() async {
    setState(() => _voiceEnabled = !_voiceEnabled);
    if (_voiceEnabled) {
      await _speakCurrentStep();
    } else {
      try {
        await _tts.stop();
      } catch (_) {}
    }
  }

  Future<void> _finishOnboarding() async {
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kOnboardingSeenKey, true);
    } catch (_) {}

    if (!mounted) return;
    if (widget.fromSettings && context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.home);
    }
  }

  void _nextPage() {
    if (_currentPage < _steps.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _pageCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final step = _steps[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 560,
          child: Column(
            children: [
              // ── Barre supérieure : Logo + Audio + Passer ─────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.paddingPageH,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const MobiLogo(size: 32),
                    const SizedBox(width: 8),
                    Text(
                      'Guide MonCoin',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const Spacer(),
                    // Bouton narration vocale
                    IconButton.filledTonal(
                      onPressed: _toggleVoice,
                      tooltip: _voiceEnabled ? 'Couper la voix' : 'Activer la voix',
                      icon: Icon(
                        _voiceEnabled
                            ? (_isSpeaking
                                ? Icons.graphic_eq_rounded
                                : Icons.volume_up_rounded)
                            : Icons.volume_off_rounded,
                        color: _voiceEnabled ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: _finishOnboarding,
                      child: Text(
                        widget.fromSettings ? 'Fermer' : 'Passer',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Carrousel animé des 4 étapes ─────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _steps.length,
                  onPageChanged: (idx) {
                    setState(() => _currentPage = idx);
                    if (_voiceEnabled) {
                      _speakCurrentStep();
                    }
                  },
                  itemBuilder: (context, index) {
                    final s = _steps[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.paddingPageH,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Illustration animée
                          AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, child) {
                              final scale = 1.0 + (_pulseCtrl.value * 0.05);
                              return Transform.scale(scale: scale, child: child);
                            },
                            child: Container(
                              width: 164,
                              height: 164,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    s.accentColor.withValues(alpha: 0.24),
                                    s.accentColor.withValues(alpha: 0.06),
                                  ],
                                ),
                                border: Border.all(
                                  color: s.accentColor.withValues(alpha: 0.35),
                                  width: 2,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Icon(s.icon, size: 74, color: s.accentColor),
                                  Positioned(
                                    right: 26,
                                    bottom: 26,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.surfaceDark
                                            : Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.14),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        s.secondaryIcon,
                                        size: 22,
                                        color: s.accentColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Titre
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Description
                          Text(
                            s.subtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Points clés
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.surfaceVariantDark
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: s.highlights
                                  .map(
                                    (h) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 18,
                                            color: s.accentColor,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              h,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // ── Indicateurs & Bouton Suivant / Commencer ─────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_steps.length, (i) {
                        final active = i == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? step.accentColor
                                : AppColors.neutral300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: step.accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _nextPage,
                        child: Text(
                          _currentPage == _steps.length - 1
                              ? 'Commencer l\'aventure'
                              : 'Suivant',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
