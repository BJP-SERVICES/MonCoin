import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_dimensions.dart';
import '../router/route_names.dart';
import 'mobi_button.dart';

/// Feuille modale affichée quand un visiteur tente une action réservée aux membres
class MemberActionSheet extends StatelessWidget {
  final String? featureTitle;
  const MemberActionSheet({super.key, this.featureTitle});

  /// Ouvre la feuille
  static Future<void> show(BuildContext context, {String? featureTitle}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberActionSheet(featureTitle: featureTitle),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusXxl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.paddingPageH,
        AppDimensions.spacingM,
        AppDimensions.paddingPageH,
        bottom + AppDimensions.spacingXxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppColors.neutral300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: AppDimensions.spacingXxl),
          // Icône
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle),
            child:
                const Icon(Icons.lock_open_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: AppDimensions.spacingXl),
          Text(
            featureTitle ?? AppStrings.memberActionTitle,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.spacingM),
          Text(
            AppStrings.memberActionSubtitle,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppDimensions.spacingXxxl),
          MobiButton(
            label: AppStrings.joinMobi,
            icon: Icons.person_add_rounded,
            onPressed: () {
              Navigator.of(context).pop();
              context.push(RouteNames.signUp);
            },
          ),
          const SizedBox(height: AppDimensions.spacingM),
          MobiButton.outlined(
            label: AppStrings.signIn,
            onPressed: () {
              Navigator.of(context).pop();
              context.push(RouteNames.signIn);
            },
          ),
          const SizedBox(height: AppDimensions.spacingM),
          MobiButton.text(
            label: AppStrings.close,
            isFullWidth: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
