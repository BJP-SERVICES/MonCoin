import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../auth/data/services/auth_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String supportEmail = 'biyogmamj@gmail.com';
  static const String supportPhone = '+237688559900';
  static const String supportPhoneDisplay = '+237 688 55 99 00';
  static const String appVersion = '1.0.0 (Build 1)';

  Future<void> _launchUrl(
    BuildContext context,
    String urlString, {
    String? errorMessage,
  }) async {
    final uri = Uri.parse(urlString);
    try {
      bool launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        launched = false;
      }
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage ?? 'Impossible d\'ouvrir l\'application correspondante.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage ?? 'Erreur lors de l\'ouverture du lien.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _openWhatsApp(BuildContext context, bool isEnglish) {
    final text = isEnglish
        ? 'Hello MonCoin team, I would like to contact you regarding the application.'
        : 'Bonjour l\'équipe MonCoin, je souhaite vous contacter au sujet de l\'application.';
    final url = 'https://wa.me/237688559900?text=${Uri.encodeComponent(text)}';
    _launchUrl(
      context,
      url,
      errorMessage: isEnglish
          ? 'WhatsApp is not installed. Contact number: +237 688 55 99 00'
          : 'WhatsApp n\'est pas installé. Numéro : +237 688 55 99 00',
    );
  }

  void _openEmail(BuildContext context, bool isEnglish) {
    final subject = isEnglish ? 'Contact MonCoin Support' : 'Contact Support MonCoin';
    final url = 'mailto:$supportEmail?subject=${Uri.encodeComponent(subject)}';
    _launchUrl(
      context,
      url,
      errorMessage: isEnglish
          ? 'No email app found. Contact email: $supportEmail'
          : 'Aucune application de messagerie trouvée. Email : $supportEmail',
    );
  }

  void _openCall(BuildContext context) {
    _launchUrl(
      context,
      'tel:$supportPhone',
      errorMessage: 'Impossible de lancer l\'appel. Numéro : $supportPhoneDisplay',
    );
  }

  void _showGoogleAccountDialog(BuildContext context, bool isEnglish) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.g_mobiledata_rounded, size: 32, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              isEnglish ? 'Google Account' : 'Compte Google',
              style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
            ),
          ],
        ),
        content: Text(
          isEnglish
              ? 'Your MonCoin account is secured with Google OAuth. Your password and recovery options are managed directly by Google.'
              : 'Votre compte MonCoin est connecté via Google. Votre mot de passe et vos options de récupération sont gérés de manière sécurisée par Google.',
          style: const TextStyle(height: 1.4, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEnglish ? 'Close' : 'Fermer'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _launchUrl(context, 'https://myaccount.google.com/security');
            },
            child: Text(isEnglish ? 'Manage Google Security' : 'Gérer la sécurité Google'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, WidgetRef ref, bool isEnglish) {
    final formKey = GlobalKey<FormState>();
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.lock_reset_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isEnglish ? 'Change Password' : 'Modifier le mot de passe',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Poppins', fontSize: 17),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEnglish
                        ? 'For security reasons, please confirm your current password before setting a new one.'
                        : 'Pour votre sécurité, confirmez votre mot de passe actuel avant de définir le nouveau.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: currentPassCtrl,
                    obscureText: obscureCurrent,
                    decoration: InputDecoration(
                      labelText: isEnglish ? 'Current Password' : 'Mot de passe actuel',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setState(() => obscureCurrent = !obscureCurrent),
                      ),
                    ),
                    validator: (v) => (v == null || v.isEmpty) ? (isEnglish ? 'Required' : 'Requis') : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newPassCtrl,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: isEnglish ? 'New Password' : 'Nouveau mot de passe',
                      prefixIcon: const Icon(Icons.vpn_key_outlined, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setState(() => obscureNew = !obscureNew),
                      ),
                    ),
                    validator: MobiValidators.password,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmPassCtrl,
                    obscureText: obscureConfirm,
                    decoration: InputDecoration(
                      labelText: isEnglish ? 'Confirm New Password' : 'Confirmer le mot de passe',
                      prefixIcon: const Icon(Icons.check_rounded, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setState(() => obscureConfirm = !obscureConfirm),
                      ),
                    ),
                    validator: (v) {
                      if (v != newPassCtrl.text) {
                        return isEnglish ? 'Passwords do not match' : 'Les mots de passe ne correspondent pas';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(ctx),
              child: Text(isEnglish ? 'Cancel' : 'Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: loading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => loading = true);
                      try {
                        await ref.read(authProvider.notifier).changePassword(
                              currentPassword: currentPassCtrl.text,
                              newPassword: newPassCtrl.text,
                            );
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          MobiSnackbar.success(
                            context,
                            isEnglish
                                ? 'Password updated successfully!'
                                : 'Mot de passe mis à jour avec succès !',
                          );
                        }
                      } catch (e) {
                        setState(() => loading = false);
                        if (context.mounted) {
                          MobiSnackbar.error(
                            context,
                            isEnglish
                                ? 'Current password incorrect or update failed.'
                                : 'Mot de passe actuel incorrect ou erreur de mise à jour.',
                          );
                        }
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(isEnglish ? 'Update' : 'Mettre à jour'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref, bool isEnglish) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEnglish ? 'Log Out' : 'Déconnexion'),
        content: Text(
          isEnglish
              ? 'Are you sure you want to log out of MonCoin?'
              : 'Êtes-vous sûr de vouloir vous déconnecter de MonCoin ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEnglish ? 'Cancel' : 'Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(authProvider.notifier).signOut();
              if (context.mounted) {
                MobiSnackbar.info(
                  context,
                  isEnglish ? 'Logged out successfully.' : 'Vous êtes déconnecté.',
                );
              }
            },
            child: Text(isEnglish ? 'Log Out' : 'Se déconnecter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider);
    final currentLang = ref.watch(appLanguageProvider);
    final isLite = ref.watch(mobiLiteModeProvider);
    final isEnglish = currentLang == 'en';
    final isAuth = ref.watch(isAuthenticatedProvider);
    final isGoogleAccount = AuthService.instance.isGoogleAccount;

    final theme = Theme.of(context);
    final cardColor = theme.cardColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEnglish ? 'Settings & About' : 'Paramètres & À propos',
          style: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
        ),
        elevation: 0,
      ),
      body: ResponsiveCenter(
        maxWidth: 680,
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingPageH,
            vertical: AppDimensions.spacingL,
          ),
        children: [
          // ── 1. PRÉFÉRENCES GÉNÉRALES ─────────────────────────────
          _SectionTitle(title: isEnglish ? 'Preferences' : 'Préférences de l\'application'),
          Card(
            elevation: 0,
            color: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              children: [
                // Thème Sombre / Clair
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    isEnglish ? 'Dark Theme' : 'Mode Sombre',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    isEnglish
                        ? (isDark ? 'Dark mode enabled' : 'Light mode enabled')
                        : (isDark ? 'Affichage sombre actif' : 'Affichage clair actif'),
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  value: isDark,
                  activeTrackColor: AppColors.primary,
                  onChanged: (val) {
                    ref.read(themeModeProvider.notifier).state = val;
                  },
                ),
                const Divider(height: 1, indent: 56),

                // Langue (Français / Anglais)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.language_rounded, color: AppColors.secondary, size: 20),
                  ),
                  title: Text(
                    isEnglish ? 'Language' : 'Langue',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    isEnglish ? 'English (Anglais)' : 'Français (French)',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: DropdownButton<String>(
                    value: currentLang,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: 'fr',
                        child: Text('🇫🇷 Français'),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text('🇬🇧 English'),
                      ),
                    ],
                    onChanged: (newLang) {
                      if (newLang != null) {
                        ref.read(appLanguageProvider.notifier).state = newLang;
                      }
                    },
                  ),
                ),
                const Divider(height: 1, indent: 56),

                // Mode MOBI Lite (Économie de données)
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.speed_rounded, color: AppColors.accent, size: 20),
                  ),
                  title: Text(
                    isEnglish ? 'MOBI Lite Mode' : 'Mode MOBI Lite',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    isEnglish
                        ? 'Compress images and reduce mobile data usage'
                        : 'Économise le forfait data et accélère les chargements',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  value: isLite,
                  activeTrackColor: AppColors.accent,
                  onChanged: (val) {
                    ref.read(mobiLiteModeProvider.notifier).state = val;
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXxl),

          // ── 2. COMPTE & SÉCURITÉ ──────────────────────────────────
          _SectionTitle(title: isEnglish ? 'Account & Security' : 'Compte & Sécurité'),
          Card(
            elevation: 0,
            color: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              children: [
                if (isAuth) ...[
                  // Modifier le mot de passe
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lock_reset_rounded, color: AppColors.primary, size: 20),
                    ),
                    title: Text(
                      isEnglish ? 'Change Password' : 'Modifier le mot de passe',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                    ),
                    subtitle: Text(
                      isGoogleAccount
                          ? (isEnglish ? 'Managed securely by Google' : 'Compte géré de manière sécurisée par Google')
                          : (isEnglish ? 'Update your account password' : 'Mettez à jour le mot de passe de votre compte'),
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () {
                      if (isGoogleAccount) {
                        _showGoogleAccountDialog(context, isEnglish);
                      } else {
                        _showChangePasswordDialog(context, ref, isEnglish);
                      }
                    },
                  ),
                  const Divider(height: 1, indent: 56),

                  // Déconnexion
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                    ),
                    title: Text(
                      isEnglish ? 'Log Out' : 'Se déconnecter',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins', color: AppColors.error),
                    ),
                    subtitle: Text(
                      isEnglish ? 'Sign out of your account on this device' : 'Fermer votre session sur cet appareil',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => _showLogoutDialog(context, ref, isEnglish),
                  ),
                ] else ...[
                  // Se connecter
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.login_rounded, color: AppColors.primary, size: 20),
                    ),
                    title: Text(
                      isEnglish ? 'Sign In / Sign Up' : 'Se connecter / S\'inscrire',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins', color: AppColors.primary),
                    ),
                    subtitle: Text(
                      isEnglish ? 'Create an account to unlock all features' : 'Créez un compte pour débloquer toutes les fonctionnalités',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                    onTap: () => context.push(RouteNames.signIn),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXxl),

          // ── 3. CONTACTER L'ÉQUIPE MOBI ────────────────────────────
          _SectionTitle(title: isEnglish ? 'Contact the MOBI Team' : 'Contacter l\'équipe MOBI'),
          Card(
            elevation: 0,
            color: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              children: [
                // WhatsApp officiel
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.chat_rounded, color: Color(0xFF25D366), size: 20),
                  ),
                  title: const Text(
                    'WhatsApp Support',
                    style: TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    supportPhoneDisplay,
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _openWhatsApp(context, isEnglish),
                ),
                const Divider(height: 1, indent: 56),

                // Email officiel
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.email_outlined, color: AppColors.primary, size: 20),
                  ),
                  title: Text(
                    isEnglish ? 'Email Address' : 'Adresse E-mail',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    supportEmail,
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _openEmail(context, isEnglish),
                ),
                const Divider(height: 1, indent: 56),

                // Appel téléphonique
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.phone_outlined, color: AppColors.accent, size: 20),
                  ),
                  title: Text(
                    isEnglish ? 'Phone Call' : 'Appel Téléphonique',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    supportPhoneDisplay,
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _openCall(context),
                ),
                const Divider(height: 1, indent: 56),

                // Revoir le tutoriel vocal interactif
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.play_circle_outline_rounded, color: AppColors.secondary, size: 20),
                  ),
                  title: Text(
                    isEnglish ? 'Replay App Tutorial' : 'Revoir le tutoriel (Guide vocal)',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  subtitle: Text(
                    isEnglish
                        ? 'Interactive guide: locations, posts & messaging'
                        : 'Guide interactif : localisation, publication & messages',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => context.push('${RouteNames.onboarding}?replay=1'),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXxl),

          // ── 4. À PROPOS DE MOBI ──────────────────────────────────
          _SectionTitle(title: isEnglish ? 'About MOBI' : 'À propos de MOBI'),
          Card(
            elevation: 0,
            color: cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusL),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              children: [
                // Logo & Description rapide
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                        ),
                        child: const Center(
                          child: Text(
                            'MC',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'MonCoin',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isEnglish
                                  ? 'Discover the best of Cameroon'
                                  : 'Découvrez le meilleur du Cameroun',
                              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Version $appVersion • Made in Cameroun 🇨🇲',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Présentation / Mission
                ListTile(
                  leading: const Icon(Icons.flag_rounded, color: AppColors.primary),
                  title: Text(
                    isEnglish ? 'Our Mission' : 'Notre Mission',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _showMissionDialog(context, isEnglish),
                ),
                const Divider(height: 1, indent: 56),

                // Conditions d'utilisation
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: AppColors.secondary),
                  title: Text(
                    isEnglish ? 'Terms of Service (ToS)' : 'Conditions d\'Utilisation (CGU)',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _showTermsDialog(context, isEnglish),
                ),
                const Divider(height: 1, indent: 56),

                // Politique de confidentialité
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.accent),
                  title: Text(
                    isEnglish ? 'Privacy Policy' : 'Politique de Confidentialité',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Poppins'),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () => _showPrivacyDialog(context, isEnglish),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppDimensions.spacingXxl),

          // Copyright & Crédits Made in Cameroun
          Center(
            child: Text(
              '© 2026 MonCoin • Made in Cameroun 🇨🇲\nBIYOGMAM JAMES PHILIPPE • biyogmamj@gmail.com',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: AppColors.textSecondary.withValues(alpha: 0.85),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
        ),
      ),
    );
  }

  void _showMissionDialog(BuildContext context, bool isEnglish) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.flag_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(isEnglish ? 'Our Mission' : 'Notre Mission',
                style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            isEnglish
                ? 'MonCoin is the reference community application designed to help locals and tourists discover the best places in Cameroon: restaurants, hotels, beaches, relaxation spots, parks, and cultural activities.\n\nMade in Cameroun by BIYOGMAM JAMES PHILIPPE (biyogmamj@gmail.com), our goal is to promote local tourism, showcase Cameroonian businesses, and offer an authentic, community-driven guide with verified ratings and recommendations.'
                : 'MonCoin est l\'application communautaire de référence conçue pour faire découvrir aux résidents et aux touristes les meilleurs endroits du Cameroun : restaurants, hôtels, plages, espaces de détente, parcs et loisirs.\n\nMade in Cameroun par BIYOGMAM JAMES PHILIPPE (biyogmamj@gmail.com), notre mission est de valoriser le tourisme local, soutenir les établissements camerounais et offrir un guide authentique, participatif et fiable grâce aux notes et recommandations de la communauté.',
            style: const TextStyle(height: 1.4, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEnglish ? 'Close' : 'Fermer'),
          ),
        ],
      ),
    );
  }

  void _showTermsDialog(BuildContext context, bool isEnglish) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isEnglish ? 'Terms of Service' : 'Conditions d\'Utilisation',
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Text(
            isEnglish
                ? '1. Acceptance: By using MonCoin, you agree to these terms.\n2. Respect: Harassment, hate speech, and fraudulent publications are strictly prohibited.\n3. Content: Users are responsible for the photos, reviews, and messages they post.\n4. Moderation: MonCoin reserves the right to remove any inappropriate content and suspend abusive accounts.'
                : '1. Acceptation : L\'utilisation de MonCoin implique l\'adhésion intégrale aux présentes conditions.\n2. Respect : Tout comportement haineux, propos injurieux ou publication frauduleuse est formellement interdit.\n3. Contenu : Les membres sont responsables des photos, avis et messages qu\'ils partagent.\n4. Modération : L\'équipe MonCoin se réserve le droit de supprimer tout contenu inapproprié et de suspendre les comptes enfreignant ces règles.',
            style: const TextStyle(height: 1.4, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEnglish ? 'Understood' : 'Compris'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context, bool isEnglish) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isEnglish ? 'Privacy Policy' : 'Protection des Données',
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Text(
            isEnglish
                ? 'Your privacy is paramount. MonCoin only collects the information necessary to provide and improve its services (email, username, optional profile photo, and GPS location when publishing).\n\nYour personal data is never sold to third parties. Private messages are encrypted and accessible only to participants.'
                : 'Votre vie privée est essentielle. MonCoin recueille uniquement les informations nécessaires au bon fonctionnement de l\'application (email, pseudo, photo facultative et géolocalisation lors des publications).\n\nVos données ne sont jamais vendues à des tiers. Les conversations privées sont strictement confidentielles entre les membres concernés.',
            style: const TextStyle(height: 1.4, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isEnglish ? 'Close' : 'Fermer'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: 0.8,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }
}
