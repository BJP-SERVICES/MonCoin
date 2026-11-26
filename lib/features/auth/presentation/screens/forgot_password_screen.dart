import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../providers/auth_providers.dart';

/// Écran complet de récupération de mot de passe en 3 étapes sécurisées :
/// 1. Saisie de l'e-mail & envoi du code OTP.
/// 2. Saisie et vérification du code à 6 chiffres (avec limitation des tentatives).
/// 3. Saisie, confirmation et enregistrement du nouveau mot de passe.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  int _currentStep = 0; // 0: Email, 1: Code OTP, 2: Nouveau mot de passe, 3: Succès

  final _formKeyEmail = GlobalKey<FormState>();
  final _formKeyCode = GlobalKey<FormState>();
  final _formKeyPassword = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _loading = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  // Sécurité anti-bruteforce locale (maximum 5 tentatives)
  int _remainingAttempts = 5;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  // ── Étape 1 : Envoi du code par e-mail ──────────────────────────────
  Future<void> _sendVerificationCode() async {
    if (!_formKeyEmail.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref.read(authProvider.notifier).resetPassword(_emailCtrl.text.trim());
      if (mounted) {
        setState(() {
          _currentStep = 1;
          _remainingAttempts = 5;
        });
        MobiSnackbar.success(
          context,
          'Code envoyé ! Vérifiez votre boîte de réception et vos spams.',
        );
      }
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(
          context,
          'Impossible d\'envoyer le code. Vérifiez votre adresse e-mail.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Étape 2 : Vérification du code OTP ─────────────────────────────
  Future<void> _verifyCode() async {
    if (!_formKeyCode.currentState!.validate()) return;

    if (_remainingAttempts <= 0) {
      MobiSnackbar.error(
        context,
        'Trop de tentatives infructueuses. Veuillez demander un nouveau code.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref.read(authProvider.notifier).verifyRecoveryOtp(
            email: _emailCtrl.text.trim(),
            token: _codeCtrl.text.trim(),
          );
      if (mounted) {
        setState(() => _currentStep = 2);
        MobiSnackbar.success(
          context,
          'Code validé avec succès. Définissez votre nouveau mot de passe.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _remainingAttempts--;
        });
        MobiSnackbar.error(
          context,
          _remainingAttempts > 0
              ? 'Code incorrect ou expiré. Il vous reste $_remainingAttempts tentative(s).'
              : 'Tentatives épuisées. Veuillez renvoyer un nouveau code.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Étape 3 : Enregistrement du nouveau mot de passe ───────────────
  Future<void> _saveNewPassword() async {
    if (!_formKeyPassword.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    try {
      await ref.read(authProvider.notifier).updatePassword(_newPasswordCtrl.text);
      if (mounted) {
        setState(() => _currentStep = 3);
      }
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(
          context,
          'Erreur lors du changement de mot de passe. Veuillez réessayer.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.resetPassword),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentStep > 0 && _currentStep < 3
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _currentStep--),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingPageH),
          child: switch (_currentStep) {
            0 => _buildStepEmail(),
            1 => _buildStepCode(),
            2 => _buildStepNewPassword(),
            _ => _buildStepSuccess(),
          },
        ),
      ),
    );
  }

  // ── 1. Vue Étape 1 : Email ──────────────────────────────────────────
  Widget _buildStepEmail() {
    return Form(
      key: _formKeyEmail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingXxl),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.lock_reset_rounded, size: 40, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          Text(AppStrings.resetPassword, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            'Entrez l\'adresse e-mail associée à votre compte MOBI. Nous vous enverrons un code de vérification sécurisé.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _sendVerificationCode(),
            decoration: const InputDecoration(
              labelText: AppStrings.email,
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: MobiValidators.email,
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          MobiButton(
            label: 'Envoyer le code de vérification',
            onPressed: _loading ? null : _sendVerificationCode,
            isLoading: _loading,
            icon: Icons.send_rounded,
          ),
          const SizedBox(height: AppDimensions.spacingXl),
          // Information pour comptes Google
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Si vous vous connectez avec Google, utilisez directement l\'outil de récupération de votre compte Google.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Vue Étape 2 : Code OTP ───────────────────────────────────────
  Widget _buildStepCode() {
    return Form(
      key: _formKeyCode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingXxl),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.pin_rounded, size: 40, color: AppColors.accent),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          Text('Code de vérification', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            'Un code à 6 chiffres a été envoyé à :\n${_emailCtrl.text.trim()}\n\nCe code est valable pendant 10 minutes.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          TextFormField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: '000000',
              counterText: '',
              prefixIcon: const Icon(Icons.security_rounded),
              helperText: '$_remainingAttempts tentative(s) restante(s)',
            ),
            validator: (val) {
              if (val == null || val.trim().length < 6) {
                return 'Veuillez saisir le code complet à 6 chiffres';
              }
              return null;
            },
            onFieldSubmitted: (_) => _verifyCode(),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          MobiButton(
            label: 'Vérifier le code',
            onPressed: _loading || _remainingAttempts <= 0 ? null : _verifyCode,
            isLoading: _loading,
            icon: Icons.check_circle_outline_rounded,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Renvoyer un nouveau code'),
              onPressed: _loading ? null : () => _sendVerificationCode(),
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Vue Étape 3 : Nouveau mot de passe ───────────────────────────
  Widget _buildStepNewPassword() {
    return Form(
      key: _formKeyPassword,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingXxl),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.secondarySurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.vpn_key_rounded, size: 40, color: AppColors.secondary),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          Text('Nouveau mot de passe', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            'Choisissez un mot de passe sécurisé contenant au moins 6 caractères.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          TextFormField(
            controller: _newPasswordCtrl,
            obscureText: _obscureNewPassword,
            decoration: InputDecoration(
              labelText: 'Nouveau mot de passe',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureNewPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
            ),
            validator: MobiValidators.password,
          ),
          const SizedBox(height: AppDimensions.spacingL),
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: _obscureConfirmPassword,
            decoration: InputDecoration(
              labelText: 'Confirmer le nouveau mot de passe',
              prefixIcon: const Icon(Icons.lock_reset_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
              ),
            ),
            validator: (val) {
              if (val != _newPasswordCtrl.text) {
                return 'Les deux mots de passe ne correspondent pas';
              }
              return null;
            },
            onFieldSubmitted: (_) => _saveNewPassword(),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          MobiButton(
            label: 'Enregistrer le nouveau mot de passe',
            onPressed: _loading ? null : _saveNewPassword,
            isLoading: _loading,
            icon: Icons.save_rounded,
          ),
        ],
      ),
    );
  }

  // ── 4. Vue Étape 4 : Succès final ───────────────────────────────────
  Widget _buildStepSuccess() {
    return Column(
      children: [
        const SizedBox(height: AppDimensions.spacingXxxl),
        Center(
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.secondarySurface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded, size: 56, color: AppColors.secondary),
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXxl),
        Text(
          'Mot de passe mis à jour !',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.secondary),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        Text(
          'Votre mot de passe a été réinitialisé avec succès.\nVous pouvez désormais vous connecter en toute sécurité.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spacingXxxl),
        MobiButton(
          label: 'Se connecter à MOBI',
          onPressed: () {
            context.go(RouteNames.signIn);
          },
          icon: Icons.login_rounded,
        ),
      ],
    );
  }
}
