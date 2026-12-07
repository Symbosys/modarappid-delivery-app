import 'package:flutter/material.dart';

/// Centered ModaRappid Delivery Partner lockup: speed-streak shopping bag,
/// italic deep-purple wordmark, and purple gradient `Delivery Partner` pill.
class ModaPartnerBrandLockup extends StatelessWidget {
  const ModaPartnerBrandLockup({
    super.key,
    this.compact = false,
  });

  /// Compact sizing for Login / Auth screens; standard sizing for SplashScreen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bagWidth = compact ? 92.0 : 122.0;
    final bagHeight = compact ? 58.0 : 78.0;
    final wordmarkSize = compact ? 27.5 : 33.0;
    final badgeHorizontal = compact ? 18.0 : 24.0;
    final badgeVertical = compact ? 5.0 : 7.0;
    final badgeFontSize = compact ? 13.5 : 16.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: bagWidth,
          height: bagHeight,
          child: const CustomPaint(
            painter: _SpeedBagMarkPainter(),
          ),
        ),
        SizedBox(height: compact ? 6 : 10),
        Text(
          'ModaRappid',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: wordmarkSize,
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.italic,
            letterSpacing: -0.4,
            color: const Color(0xFF5610A6),
            height: 1.08,
          ),
        ),
        SizedBox(height: compact ? 7 : 10),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: badgeHorizontal,
            vertical: badgeVertical,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            'Delivery Partner',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: badgeFontSize,
              fontWeight: FontWeight.w600,
              fontStyle: FontStyle.italic,
              color: Colors.white,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );
  }
}

class _SpeedBagMarkPainter extends CustomPainter {
  const _SpeedBagMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final streakPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTWH(0, h * 0.25, w * 0.5, h * 0.65));

    final streaks = <List<double>>[
      [w * 0.19, h * 0.34, w * 0.39, 3.0],
      [w * 0.08, h * 0.45, w * 0.38, 3.4],
      [w * 0.02, h * 0.56, w * 0.37, 3.6],
      [w * 0.11, h * 0.67, w * 0.36, 3.2],
      [w * 0.21, h * 0.78, w * 0.36, 2.8],
    ];

    for (final s in streaks) {
      final leftX = s[0];
      final centerY = s[1];
      final rightX = s[2];
      final halfThick = s[3] / 2;

      final p = Path()
        ..moveTo(leftX, centerY)
        ..quadraticBezierTo(
          (leftX + rightX) * 0.55,
          centerY - halfThick,
          rightX,
          centerY - halfThick,
        )
        ..arcToPoint(
          Offset(rightX, centerY + halfThick),
          radius: Radius.circular(halfThick),
        )
        ..quadraticBezierTo(
          (leftX + rightX) * 0.55,
          centerY + halfThick,
          leftX,
          centerY,
        )
        ..close();
      canvas.drawPath(p, streakPaint);
    }

    final bagGradient = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF9D4EDD), Color(0xFF6D28D9)],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ).createShader(Rect.fromLTWH(w * 0.34, h * 0.24, w * 0.62, h * 0.68));

    final bagPath = Path()
      ..moveTo(w * 0.48, h * 0.29)
      ..lineTo(w * 0.89, h * 0.29)
      ..quadraticBezierTo(w * 0.94, h * 0.29, w * 0.93, h * 0.36)
      ..lineTo(w * 0.88, h * 0.84)
      ..quadraticBezierTo(w * 0.87, h * 0.91, w * 0.80, h * 0.91)
      ..lineTo(w * 0.42, h * 0.91)
      ..quadraticBezierTo(w * 0.36, h * 0.91, w * 0.37, h * 0.84)
      ..lineTo(w * 0.42, h * 0.36)
      ..quadraticBezierTo(w * 0.43, h * 0.29, w * 0.48, h * 0.29)
      ..close();
    canvas.drawPath(bagPath, bagGradient);

    final lipPaint = Paint()
      ..color = const Color(0xFF5B21B6).withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(w * 0.48, h * 0.31),
      Offset(w * 0.88, h * 0.31),
      lipPaint,
    );

    final handlePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF9D4EDD), Color(0xFF6D28D9)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(w * 0.56, h * 0.04, w * 0.26, h * 0.30))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final handlePath = Path()
      ..moveTo(w * 0.57, h * 0.33)
      ..cubicTo(
        w * 0.58,
        h * 0.04,
        w * 0.82,
        h * 0.04,
        w * 0.80,
        h * 0.33,
      );
    canvas.drawPath(handlePath, handlePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Compact horizontal brand lockup used in Dashboard & Onboarding headers:
/// slanted speed-bag icon + italic `ModaRappid` + `Delivery Partner` gradient pill.
class ModaCompactPartnerBrand extends StatelessWidget {
  const ModaCompactPartnerBrand({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 48,
          height: 36,
          child: CustomPaint(painter: _SpeedBagMarkPainter()),
        ),
        const SizedBox(width: 6),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'ModaRappid',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                fontStyle: FontStyle.italic,
                letterSpacing: -0.3,
                color: Color(0xFF5610A6),
                height: 1.05,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2.5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Delivery Partner',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
