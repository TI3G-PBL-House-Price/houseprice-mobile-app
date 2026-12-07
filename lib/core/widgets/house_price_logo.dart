import 'package:flutter/material.dart';

/// Varian tampilan logo HousePrice (Konsep B: Roofline Analytics).
enum HousePriceLogoVariant {
  /// Lencana kotak membulat dengan latar Navy/Royal Blue (default Header, Splash, Auth).
  badge,

  /// Simbol vektor tanpa latar untuk permukaan terang (Navy & Royal Blue).
  markLight,

  /// Simbol vektor tanpa latar untuk permukaan gelap (Slate White & Bright Blue).
  markDark,
}

/// Widget vektor resmi HousePrice ("Roofline Analytics").
/// Dirender dengan CustomPainter pada koordinat 64x64 agar tetap tajam di semua DPI.
class HousePriceLogo extends StatelessWidget {
  const HousePriceLogo({
    super.key,
    this.size = 32,
    this.variant = HousePriceLogoVariant.badge,
    this.borderRadius,
  });

  final double size;
  final HousePriceLogoVariant variant;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    if (variant == HousePriceLogoVariant.markLight) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: const _RooflineAnalyticsPainter(
            roofColor: Color(0xFF0B192E),
            barBaseColor: Color(0xFF0B192E),
            barAccentColor: Color(0xFF0A58CA),
          ),
        ),
      );
    }

    if (variant == HousePriceLogoVariant.markDark) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: const _RooflineAnalyticsPainter(
            roofColor: Color(0xFFF8FAFC),
            barBaseColor: Color(0xFFF8FAFC),
            barAccentColor: Color(0xFF3B82F6),
          ),
        ),
      );
    }

    final radius = borderRadius ?? (size * 0.25).clamp(6.0, 28.0);
    final innerPadding = size * 0.14;

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(innerPadding),
      decoration: BoxDecoration(
        color: isDarkTheme ? const Color(0xFF0B192E) : null,
        gradient: isDarkTheme
            ? null
            : const LinearGradient(
                colors: [Color(0xFF001D4A), Color(0xFF0A58CA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(radius),
        border: isDarkTheme
            ? Border.all(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.30),
                width: 1,
              )
            : null,
        boxShadow: isDarkTheme || size < 44
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0B192E).withValues(alpha: 0.20),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: CustomPaint(
        painter: _RooflineAnalyticsPainter(
          roofColor: Colors.white,
          barBaseColor: Colors.white,
          barAccentColor:
              isDarkTheme ? const Color(0xFF3B82F6) : const Color(0xFF60A5FA),
        ),
      ),
    );
  }
}

class _RooflineAnalyticsPainter extends CustomPainter {
  const _RooflineAnalyticsPainter({
    required this.roofColor,
    required this.barBaseColor,
    required this.barAccentColor,
  });

  final Color roofColor;
  final Color barBaseColor;
  final Color barAccentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;

    canvas.save();
    canvas.scale(sx, sy);

    final roofPaint = Paint()
      ..color = roofColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final roofPath = Path()
      ..moveTo(9, 28)
      ..lineTo(32, 8)
      ..lineTo(55, 28)
      ..lineTo(50, 32.5)
      ..lineTo(32, 16.5)
      ..lineTo(14, 32.5)
      ..close();

    canvas.drawPath(roofPath, roofPaint);

    final barPaint = Paint()
      ..color = barBaseColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(18, 43, 7.5, 11),
        const Radius.circular(2),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28.25, 37, 7.5, 17),
        const Radius.circular(2),
      ),
      barPaint,
    );

    final accentPaint = Paint()
      ..color = barAccentColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38.5, 31, 7.5, 23),
        const Radius.circular(2),
      ),
      accentPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RooflineAnalyticsPainter oldDelegate) {
    return oldDelegate.roofColor != roofColor ||
        oldDelegate.barBaseColor != barBaseColor ||
        oldDelegate.barAccentColor != barAccentColor;
  }
}
