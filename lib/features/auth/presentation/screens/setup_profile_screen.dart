import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/mobi_button.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../data/services/profile_service.dart';
import '../providers/auth_providers.dart';

class SetupProfileScreen extends ConsumerStatefulWidget {
  const SetupProfileScreen({super.key});

  @override
  ConsumerState<SetupProfileScreen> createState() => _SetupProfileScreenState();
}

class _SetupProfileScreenState extends ConsumerState<SetupProfileScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _nameCtrl     = TextEditingController();
  final _bioCtrl      = TextEditingController();
  String? _city;
  bool _loading = false;
  bool _checkingUsername = false;
  bool? _usernameAvailable;

  @override
  void initState() {
    super.initState();
    // Pré-remplir avec les données du profil temporaire si disponibles
    final profile = ref.read(currentProfileProvider);
    if (profile != null && !profile.isSetupComplete) {
      _nameCtrl.text = profile.displayName == 'Utilisateur MOBI'
          ? ''
          : profile.displayName;
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  // ── Vérification asynchrone du username ─────────────────────
  Future<void> _checkUsername(String value) async {
    if (value.length < 3) {
      setState(() { _usernameAvailable = null; _checkingUsername = false; });
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
      setState(() { _usernameAvailable = null; _checkingUsername = false; });
      return;
    }
    setState(() => _checkingUsername = true);
    try {
      final available =
          await ProfileService.instance.isUsernameAvailable(value.trim());
      if (mounted && _usernameCtrl.text == value) {
        setState(() {
          _usernameAvailable = available;
          _checkingUsername  = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checkingUsername = false);
    }
  }

  // ── Sauvegarde du profil ─────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_usernameAvailable == false) {
      MobiSnackbar.error(context, "Ce nom d'utilisateur est déjà pris.");
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final updatedProfile = await ProfileService.instance.setupProfile(
        username:    _usernameCtrl.text.trim(),
        displayName: _nameCtrl.text.trim(),
        city:        _city,
        bio:         _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
      );
      // Mettre à jour le profil dans Riverpod sans rechargement
      ref.read(authProvider.notifier).updateLocalProfile(updatedProfile);
      if (mounted) {
        MobiSnackbar.success(context, 'Profil créé avec succès\u00a0!');
      }
      // La navigation vers /home est gérée par le routeur via authStatus
    } catch (e) {
      if (mounted) {
        MobiSnackbar.error(
          context,
          e.toString().replaceAll('Exception: ', ''),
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
        title: const Text('Créer votre profil'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: const Text('Terminer'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingPageH),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // ── Photo de profil ──────────────────────────────
                Center(
                  child: Stack(
                    children: [
                      const CircleAvatar(
                        radius: 50,
                        backgroundColor: AppColors.primarySurface,
                        child: Icon(Icons.person_rounded,
                            size: 56, color: AppColors.primary),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary,
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt_rounded,
                                size: 16, color: Colors.white),
                            tooltip: 'Changer la photo (Phase 3)',
                            onPressed: () => MobiSnackbar.info(
                              context,
                              'La modification de photo sera disponible en Phase 3.',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.spacingM),
                Text(
                  'Votre photo de profil sera modifiable après la Phase 3.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textHint),
                ),
                const SizedBox(height: AppDimensions.spacingXxl),

                // ── Nom d'utilisateur ────────────────────────────
                TextFormField(
                  controller: _usernameCtrl,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: AppStrings.username,
                    prefixIcon: const Icon(Icons.alternate_email_rounded),
                    hintText: 'ex: jean_dupont',
                    suffixIcon: _buildUsernameStatus(),
                    helperText: '3-30 caractères, lettres, chiffres et _',
                  ),
                  onChanged: (v) {
                    setState(() => _usernameAvailable = null);
                    if (v.length >= 3) {
                      Future.delayed(const Duration(milliseconds: 600), () {
                        if (_usernameCtrl.text == v) _checkUsername(v);
                      });
                    }
                  },
                  validator: (v) {
                    final err = MobiValidators.username(v);
                    if (err != null) return err;
                    if (_usernameAvailable == false) {
                      return "Ce nom d'utilisateur est déjà pris.";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Nom affiché ───────────────────────────────────
                TextFormField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: AppStrings.displayName,
                    prefixIcon: Icon(Icons.badge_outlined),
                    hintText: 'ex: Jean Dupont',
                  ),
                  validator: MobiValidators.displayName,
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Ville ─────────────────────────────────────────
                DropdownButtonFormField<String>(
                  initialValue: _city,
                  decoration: const InputDecoration(
                    labelText: AppStrings.city,
                    prefixIcon: Icon(Icons.location_city_rounded),
                  ),
                  items: AppStrings.cameroonCities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _city = v),
                ),
                const SizedBox(height: AppDimensions.spacingL),

                // ── Biographie ────────────────────────────────────
                TextFormField(
                  controller:  _bioCtrl,
                  maxLines:    3,
                  maxLength:   300,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: AppStrings.bio,
                    prefixIcon: Icon(Icons.info_outline_rounded),
                    hintText:   'Parlez-nous de vous... (facultatif)',
                    alignLabelWithHint: true,
                  ),
                  validator: MobiValidators.bio,
                ),
                const SizedBox(height: AppDimensions.spacingXxl),

                MobiButton(
                  label:     'Créer mon profil',
                  onPressed: _loading ? null : _save,
                  isLoading: _loading,
                  icon:      Icons.check_rounded,
                ),
                const SizedBox(height: AppDimensions.spacingXl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Indicateur de disponibilité du username ───────────────────
  Widget? _buildUsernameStatus() {
    if (_checkingUsername) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_usernameAvailable == true) {
      return const Icon(Icons.check_circle_rounded, color: AppColors.success);
    }
    if (_usernameAvailable == false) {
      return const Icon(Icons.cancel_rounded, color: AppColors.error);
    }
    return null;
  }
}
