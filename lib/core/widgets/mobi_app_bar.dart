import 'package:flutter/material.dart';
import 'mobi_logo.dart';

/// AppBar standardisée MOBI avec support logo haute définition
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      toolbarHeight: 50,
      leading: leading,
      centerTitle: centerTitle,
      title: showLogo
          ? MobiLogo.horizontal(size: 26, isDark: isDark)
          : (title != null ? Text(title!) : null),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(50);
}
