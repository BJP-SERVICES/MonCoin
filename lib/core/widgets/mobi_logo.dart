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
                  'MOBI',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: size * 0.65,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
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
                'MOVE IN LIVING • CAMEROUN',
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

/// Peintre vectoriel du symbole MOBI : Pin GPS + M stylisé fluide
class _MobiEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Fond circulaire avec dégradé doux
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1E1E34), Color(0xFF141424)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final r = w / 2;
    canvas.drawCircle(Offset(r, r), r, bgPaint);

    // Bordure lumineuse subtile
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.primaryLight.withValues(alpha: 0.6),
          AppColors.accent.withValues(alpha: 0.2),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawCircle(Offset(r, r), r - (w * 0.02), borderPaint);

    // Tracé du 'M' stylisé en forme de double onde / repère découverte
    final mPath = Path();
    final mPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFF8A5C), // Orange clair éclatant
          Color(0xFFFF6B35), // Orange signature MOBI
          Color(0xFFFFB800), // Accent doré chaud
        ],
      ).createShader(Rect.fromLTWH(w * 0.2, h * 0.2, w * 0.6, h * 0.6));

    // Dessin vectoriel du M dynamique
    mPath.moveTo(w * 0.26, h * 0.72);
    mPath.lineTo(w * 0.26, h * 0.38);
    mPath.cubicTo(w * 0.26, h * 0.32, w * 0.32, h * 0.28, w * 0.38, h * 0.33);
    mPath.lineTo(w * 0.50, h * 0.49);
    mPath.lineTo(w * 0.62, h * 0.33);
    mPath.cubicTo(w * 0.68, h * 0.28, w * 0.74, h * 0.32, w * 0.74, h * 0.38);
    mPath.lineTo(w * 0.74, h * 0.72);
    mPath.cubicTo(w * 0.74, h * 0.76, w * 0.68, h * 0.76, w * 0.68, h * 0.72);
    mPath.lineTo(w * 0.68, h * 0.44);
    mPath.lineTo(w * 0.54, h * 0.61);
    mPath.cubicTo(w * 0.52, h * 0.64, w * 0.48, h * 0.64, w * 0.46, h * 0.61);
    mPath.lineTo(w * 0.32, h * 0.44);
    mPath.lineTo(w * 0.32, h * 0.72);
    mPath.cubicTo(w * 0.32, h * 0.76, w * 0.26, h * 0.76, w * 0.26, h * 0.72);
    mPath.close();

    canvas.drawPath(mPath, mPaint);

    // Point pin géolocalisation étincelant au sommet
    final dotPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Colors.white, AppColors.accent],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.50, h * 0.25), radius: w * 0.08));

    canvas.drawCircle(Offset(w * 0.50, h * 0.25), w * 0.055, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
