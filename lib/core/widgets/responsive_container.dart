import 'package:flutter/material.dart';

/// Points de rupture responsive MonCoin (Mobile / Tablette / Ordinateur)
class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double mobileMax = 720;
  static const double tabletMax = 1100;

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < mobileMax;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= mobileMax && w < tabletMax;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= tabletMax;
}

/// Centre un contenu avec une largeur maximale lisible sur Tablette / Ordinateur
/// tout en conservant 100% de la largeur sur mobile.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 640,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < ResponsiveBreakpoints.mobileMax) {
      return padding != null ? Padding(padding: padding!, child: child) : child;
    }

    Widget content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return Align(
      alignment: Alignment.topCenter,
      child: content,
    );
  }
}
