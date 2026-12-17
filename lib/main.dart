import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/providers/app_providers.dart';
import 'core/services/cache_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Mode plein écran Edge-to-Edge & orientations ───────────────
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // ── Style de la barre d'état ──────────────────────────────────
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:                    Colors.transparent,
      statusBarIconBrightness:           Brightness.dark,
      systemNavigationBarColor:          Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // ── Initialisation Supabase ───────────────────────────────────
  // Les valeurs sont injectées à la compilation via --dart-define.
  // Voir README.md pour la configuration.
  if (AppConfig.supabaseUrl.isNotEmpty && AppConfig.supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url:            AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.implicit,
        ),
        debug:          false,
      ).timeout(const Duration(seconds: 6));
    } catch (_) {
      // Ne jamais bloquer le démarrage UI si Supabase met trop de temps
    }
  }
  // Si les variables ne sont pas renseignées, l'app démarre en mode
  // dégradé (visiteur uniquement, pas de connexion Supabase).
  // Utile pour le développement UI sans backend.

  // ── Initialisation de SharedPreferences ──────────────────────
  final prefs = await SharedPreferences.getInstance();

  // ── Synchro cache hors-ligne (arrière-plan) ───────────────────
  // On ne bloque pas l'UI : synchro silencieuse après le démarrage.
  Future.delayed(const Duration(seconds: 3), () {
    CacheSyncService.instance.syncIfOnline();
  });

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MobiApp(),
    ),
  );
}
