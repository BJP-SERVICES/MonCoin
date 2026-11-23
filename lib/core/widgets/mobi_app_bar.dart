import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_typography.dart';

/// AppBar standardisée MOBI
class MobiAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool showLogo;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;

  const MobiAppBar({
    super.key,
    this.title,
    this.showLogo   = false,
    this.actions,
    this.leading,
    this.centerTitle = false,
  });

  const MobiAppBar.withLogo({
    super.key,
    this.actions,
    this.leading,
  })  : title       = null,
        showLogo    = true,
        centerTitle = false;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: leading,
      centerTitle: centerTitle,
      title: showLogo
          ? const _MobiLogoText()
          : (title != null ? Text(title!) : null),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _MobiLogoText extends StatelessWidget {
  const _MobiLogoText();

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: const TextSpan(
        children: [
          TextSpan(
            text: 'M',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: 1,
            ),
          ),
          TextSpan(
            text: 'OBI',
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.neutral900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
