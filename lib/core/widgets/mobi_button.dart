import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_typography.dart';

/// Variantes du bouton MOBI
enum MobiButtonVariant { primary, outlined, text, danger, secondary }

/// Bouton standardisé MOBI — cohérent sur toute l'application
class MobiButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isFullWidth;
  final MobiButtonVariant variant;
  final IconData? icon;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const MobiButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading  = false,
    this.isFullWidth = true,
    this.variant    = MobiButtonVariant.primary,
    this.icon,
    this.height,
    this.padding,
  });

  const MobiButton.outlined({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading  = false,
    this.isFullWidth = true,
    this.icon,
    this.height,
    this.padding,
  }) : variant = MobiButtonVariant.outlined;

  const MobiButton.text({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading  = false,
    this.isFullWidth = false,
    this.icon,
    this.height,
    this.padding,
  }) : variant = MobiButtonVariant.text;

  const MobiButton.danger({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading  = false,
    this.isFullWidth = true,
    this.icon,
    this.height,
    this.padding,
  }) : variant = MobiButtonVariant.danger;

  // ── Build ────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final h = height ?? AppDimensions.buttonHeight;
    final minSize = Size(isFullWidth ? double.infinity : 0, h);
    final shape   = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusL));

    final content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: _fgColor()),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Text(label, style: AppTypography.button),
            ],
          );

    switch (variant) {
      case MobiButtonVariant.outlined:
        return OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: minSize,
            padding: padding,
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            shape: shape,
          ),
          child: content,
        );

      case MobiButtonVariant.text:
        return TextButton(
          onPressed: isLoading ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize:
                Size(isFullWidth ? double.infinity : 0,
                    height ?? AppDimensions.buttonHeightSmall),
            padding: padding,
            shape: shape,
          ),
          child: content,
        );

      case MobiButtonVariant.danger:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: minSize,
            padding: padding,
            shape: shape,
          ),
          child: content,
        );

      case MobiButtonVariant.secondary:
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: minSize,
            padding: padding,
            shape: shape,
          ),
          child: content,
        );

      default: // primary
        return ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: minSize,
            padding: padding,
            shape: shape,
          ),
          child: content,
        );
    }
  }

  Color _fgColor() {
    switch (variant) {
      case MobiButtonVariant.outlined:
      case MobiButtonVariant.text:
        return AppColors.primary;
      default:
        return Colors.white;
    }
  }
}
