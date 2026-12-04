import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/mobi_logo.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../providers/auth_providers.dart';
import '../providers/auth_notifier.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _obscure  = true;
  bool _loading  = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Connexion e-mail ─────────────────────────────────────────
  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).signInWithEmail(
        email:    _emailCtrl.text,
        password: _passCtrl.text,
      );
      if (mounted) {
        final authState = ref.read(authProvider).value;
        if (authState?.status == MobiAuthStatus.needsSetup) {
          context.go(RouteNames.setupProfile);
        } else if (authState?.status == MobiAuthStatus.authenticated) {
          context.go(RouteNames.home);
        } else {
          final errorMsg = authState?.error ?? 'Identifiants incorrects ou compte introuvable.';
          MobiSnackbar.error(context, errorMsg);
        }
      }
    } catch (e) {
      if (mounted) {
        final stateError = ref.read(authProvider).value?.error;
        final errorMsg = (stateError != null && stateError.isNotEmpty)
            ? stateError
            : (e is AuthException
                ? e.message
                : 'Identifiants incorrects ou compte introuvable.');
        MobiSnackbar.error(context, errorMsg);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Connexion Google ──────────────────────────────────────────
  Future<void> _signInWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      await ref.read(authProvider.notifier).signInWithGoogle();
      if (mounted) {
        final authState = ref.read(authProvider).value;
        if (authState?.status == MobiAuthStatus.needsSetup) {
          context.go(RouteNames.setupProfile);
        } else if (authState?.status == MobiAuthStatus.authenticated) {
          context.go(RouteNames.home);
        } else if (authState?.error != null) {
          MobiSnackbar.error(context, authState!.error!);
        }
      }
    } catch (e) {
      if (mounted) {
        final stateError = ref.read(authProvider).value?.error;
        final errorMsg = stateError ??
            (e is AuthException
                ? e.message
                : 'Connexion Google impossible. Vérifiez la configuration.');
        MobiSnackbar.error(context, errorMsg);
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingPageH),
          child: ResponsiveCenter(
            maxWidth: 460,
            child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppDimensions.spacingXxl),

                // Logo MOBI haute définition
                Center(
                  child: MobiLogo.horizontal(
                    size: 42,
                    isDark: Theme.of(context).brightness == Brightness.dark,
                    showSubtitle: true,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXxxl),

                Text(AppStrings.signIn,
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  'Bon retour sur MonCoin\u00a0!',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppDimensions.spacingXxxl),

                // Champ e-mail
                TextFormField(
                  controller:   _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect:  false,
                  decoration: const InputDecoration(
                    labelText:  AppStrings.email,
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: MobiValidators.email,
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // Champ mot de passe
                TextFormField(
                  controller:  _passCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signIn(),
                  decoration: InputDecoration(
                    labelText:  AppStrings.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: MobiValidators.password,
                ),
                const SizedBox(height: AppDimensions.spacingM),

                // Mot de passe oublié
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push(RouteNames.forgotPassword),
                    child: const Text(AppStrings.forgotPassword),
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXxl),

                // Bouton connexion
                MobiButton(
                  label:     AppStrings.signIn,
                  onPressed: _loading ? null : _signIn,
                  isLoading: _loading,
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // Séparateur
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('ou',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary)),
                  ),
                  const Expanded(child: Divider()),
                ]),
                const SizedBox(height: AppDimensions.spacingL),

                // Bouton Google
                MobiButton.outlined(
                  label:     AppStrings.continueWithGoogle,
                  onPressed: _googleLoading ? null : _signInWithGoogle,
                  isLoading: _googleLoading,
                  icon:      Icons.g_mobiledata_rounded,
                ),
                const SizedBox(height: AppDimensions.spacingXxxl),

                // Pas de compte ?
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(AppStrings.noAccount,
                        style: Theme.of(context).textTheme.bodyMedium),
                    TextButton(
                      onPressed: () => context.pushReplacement(RouteNames.signUp),
                      child: const Text(AppStrings.createAccount),
                    ),
                  ],
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}
