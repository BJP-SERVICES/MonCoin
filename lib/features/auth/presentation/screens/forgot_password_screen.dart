import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../providers/auth_providers.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  bool _sent    = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).resetPassword(_emailCtrl.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(
          context,
          'Impossible d\'envoyer le lien. Vérifiez l\'adresse e-mail.',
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
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingPageH),
          child: _sent ? _buildSuccessState() : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimensions.spacingXxxl),
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.lock_reset_rounded,
                  size: 40, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          Text(AppStrings.resetPassword,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            'Entrez votre adresse e-mail. Nous vous enverrons un lien '
            'pour réinitialiser votre mot de passe.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppDimensions.spacingXxxl),
          TextFormField(
            controller:   _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _sendResetLink(),
            decoration: const InputDecoration(
              labelText:  AppStrings.email,
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: MobiValidators.email,
          ),
          const SizedBox(height: AppDimensions.spacingXxxl),
          MobiButton(
            label:     'Envoyer le lien',
            onPressed: _loading ? null : _sendResetLink,
            isLoading: _loading,
            icon:      Icons.send_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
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
            child: const Icon(Icons.mark_email_read_rounded,
                size: 48, color: AppColors.secondary),
          ),
        ),
        const SizedBox(height: AppDimensions.spacingXxl),
        Text(
          'Lien envoyé\u00a0!',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.secondary),
        ),
        const SizedBox(height: AppDimensions.spacingM),
        Text(
          'Un lien de réinitialisation a été envoyé à :\n${_emailCtrl.text}\n\n'
          'Vérifiez également vos spams.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppDimensions.spacingXxxl),
        MobiButton.outlined(
          label: 'Renvoyer le lien',
          onPressed: () => setState(() => _sent = false),
          icon: Icons.refresh_rounded,
        ),
      ],
    );
  }
}
