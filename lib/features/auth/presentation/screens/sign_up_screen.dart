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

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure  = true;
  bool _loading  = false;
  bool _googleLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── Inscription e-mail ───────────────────────────────────────
  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final success = await ref.read(authProvider.notifier).signUpWithEmail(
        email:    _emailCtrl.text,
        password: _passCtrl.text,
      );

      if (success && mounted) {
        // Si e-mail de confirmation envoyé → informer l'utilisateur
        final authState = ref.read(authProvider).value;
        if (authState?.supabaseUser == null) {
          // E-mail de confirmation envoyé, session non encore établie
          _showConfirmationDialog();
        } else if (authState?.status == MobiAuthStatus.needsSetup) {
          context.go(RouteNames.setupProfile);
        } else if (authState?.status == MobiAuthStatus.authenticated) {
          context.go(RouteNames.home);
        } else {
          final errorMsg = authState?.error ?? 'Erreur lors de la création du compte.';
          MobiSnackbar.error(context, errorMsg);
        }
      }
    } catch (e) {
      if (mounted) {
        final stateError = ref.read(authProvider).value?.error;
        final errorMsg = stateError ??
            (e is AuthException
                ? e.message
                : AppStrings.errorGeneric);
        MobiSnackbar.error(context, errorMsg);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Connexion Google ──────────────────────────────────────────
  Future<void> _signUpWithGoogle() async {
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

  // ── Dialog de confirmation d'e-mail ──────────────────────────
  void _showConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.mark_email_unread_rounded,
            size: 48, color: AppColors.primary),
        title: const Text('Vérifiez votre e-mail'),
        content: Text(
          'Un lien de confirmation a été envoyé à :\n${_emailCtrl.text}\n\n'
          'Cliquez sur le lien pour activer votre compte, puis connectez-vous.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go(RouteNames.signIn);
            },
            child: const Text('Aller à la connexion'),
          ),
        ],
      ),
    );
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
                const SizedBox(height: AppDimensions.spacingM),
                Center(
                  child: MobiLogo.horizontal(
                    size: 38,
                    isDark: Theme.of(context).brightness == Brightness.dark,
                    showSubtitle: true,
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingXxl),
                Text(AppStrings.createAccount,
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: AppDimensions.spacingS),
                Text(
                  'Rejoignez la communauté MonCoin',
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
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText:  AppStrings.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    helperText: 'Minimum 8 caractères',
                  ),
                  validator: MobiValidators.password,
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // Confirmation mot de passe
                TextFormField(
                  controller:  _confirmCtrl,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signUp(),
                  decoration: const InputDecoration(
                    labelText:  AppStrings.confirmPassword,
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: MobiValidators.confirmPassword(_passCtrl.text),
                ),
                const SizedBox(height: AppDimensions.spacingXxxl),

                // Bouton inscription
                MobiButton(
                  label:     AppStrings.createAccount,
                  onPressed: _loading ? null : _signUp,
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
                  onPressed: _googleLoading ? null : _signUpWithGoogle,
                  isLoading: _googleLoading,
                  icon:      Icons.g_mobiledata_rounded,
                ),
                const SizedBox(height: AppDimensions.spacingXxxl),

                // Déjà un compte ?
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(AppStrings.alreadyHaveAccount,
                        style: Theme.of(context).textTheme.bodyMedium),
                    TextButton(
                      onPressed: () =>
                          context.pushReplacement(RouteNames.signIn),
                      child: const Text(AppStrings.signIn),
                    ),
                  ],
                ),

                // Mention légale
                const SizedBox(height: AppDimensions.spacingM),
                Center(
                  child: Text(
                    "En vous inscrivant, vous acceptez nos conditions d'utilisation.",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textHint),
                  ),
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
