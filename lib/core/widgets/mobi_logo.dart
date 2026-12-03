import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Widget Logo officiel haute définition et vectoriel pour MOBI
/// Nette à toute résolution (subpixel antialiased, responsive)
class MobiLogo extends StatelessWidget {
  final double size;
  final bool isHorizontal;
  final bool isDark;
  final bool showSubtitle;

  const MobiLogo({
    super.key,
    this.size = 40,
    this.isHorizontal = false,
    this.isDark = false,
    this.showSubtitle = false,
  });

  /// Emblème vectoriel seul
  const MobiLogo.mark({
    super.key,
    this.size = 40,
  })  : isHorizontal = false,
        isDark = false,
        showSubtitle = false;

  /// Logo complet horizontal (Emblème + Typographie "MOBI")
  const MobiLogo.horizontal({
    super.key,
    this.size = 36,
    this.isDark = false,
    this.showSubtitle = false,
  }) : isHorizontal = true;

  /// Version grandiose avec lueur d'ambiance pour le SplashScreen
  const MobiLogo.splash({
    super.key,
    this.size = 96,
  })  : isHorizontal = false,
        isDark = true,
        showSubtitle = true;

  @override
  Widget build(BuildContext context) {
    if (!isHorizontal) {
      return _buildEmblem(size);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildEmblem(size),
        SizedBox(width: size * 0.28),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MonCoin',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.58,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    height: 1.0,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                Container(
                  width: size * 0.16,
                  height: size * 0.16,
                  margin: EdgeInsets.only(left: 3, top: size * 0.35),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            if (showSubtitle) ...[
              const SizedBox(height: 2),
              Text(
                'MADE IN CAMEROUN 🇨🇲',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildEmblem(double s) {
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: s * 0.3,
            offset: Offset(0, s * 0.1),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(s, s),
        painter: _MobiEmblemPainter(),
      ),
    );
  }
}

/// Peintre vectoriel du symbole MonCoin : Pièce dorée + Pin GPS découverte
class _MobiEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fond circulaire avec dégradé nuit élégant
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF23233D), Color(0xFF141424)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final r = w / 2;
    canvas.drawCircle(Offset(r, r), r, bgPaint);

    // Anneau pièce dorée / orange signature MonCoin
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFB800),
          Color(0xFFFF6B35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawCircle(Offset(r, r), r - (w * 0.045), borderPaint);

    // Silhouette Pin GPS centrale
    final pinPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFF8A5C),
          Color(0xFFFF6B35),
          Color(0xFFFFB800),
        ],
      ).createShader(Rect.fromLTWH(w * 0.22, h * 0.18, w * 0.56, h * 0.64));

    final pinPath = Path();
    pinPath.moveTo(w * 0.50, h * 0.80);
    pinPath.cubicTo(
      w * 0.26, h * 0.58,
      w * 0.24, h * 0.44,
      w * 0.24, h * 0.38,
    );
    pinPath.arcToPoint(
      Offset(w * 0.76, h * 0.38),
      radius: Radius.circular(w * 0.26),
      clockwise: true,
    );
    pinPath.cubicTo(
      w * 0.76, h * 0.44,
      w * 0.74, h * 0.58,
      w * 0.50, h * 0.80,
    );
    pinPath.close();
    canvas.drawPath(pinPath, pinPaint);

    // Cœur du Pin : pièce / étoile de découverte blanche nette
    final innerDot = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(w * 0.50, h * 0.39), w * 0.115, innerDot);

    final coreDot = Paint()..color = AppColors.primary;
    canvas.drawCircle(Offset(w * 0.50, h * 0.39), w * 0.055, coreDot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
