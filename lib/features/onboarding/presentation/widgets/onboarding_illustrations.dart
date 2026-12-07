import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Step 2 Hero: Purple delivery scooter with white shopping-bag top box & faint skyline.
class VehicleScooterIllustration extends StatelessWidget {
  const VehicleScooterIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 126,
      child: CustomPaint(painter: _VehicleScooterPainter()),
    );
  }
}

/// Step 3 Hero: Tilted Driving License ID card with purple shield check & skyline.
class DrivingLicenseIllustration extends StatelessWidget {
  const DrivingLicenseIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 132,
      child: CustomPaint(painter: _DrivingLicenseHeroPainter()),
    );
  }
}

/// Step 4 Hero: Bank pillars building, UPI phone & golden ₹ coins.
class BankUpiIllustration extends StatelessWidget {
  const BankUpiIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 122,
      child: CustomPaint(painter: _BankUpiHeroPainter()),
    );
  }
}

/// Step 5 Hero: Purple checklist clipboard, green shield check, boxes & mini scooter.
class ReviewSubmitIllustration extends StatelessWidget {
  const ReviewSubmitIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 136,
      child: CustomPaint(painter: _ReviewSubmitHeroPainter()),
    );
  }
}

/// Verification Submitted Hero: ID clipboard, scalloped green seal check & purple scooter.
class VerificationSubmittedIllustration extends StatelessWidget {
  const VerificationSubmittedIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      height: 170,
      child: CustomPaint(painter: _VerificationSubmittedHeroPainter()),
    );
  }
}

void _drawFaintSkyline(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final cx = w / 2;
  final paint = Paint()..color = const Color(0xFFF3EEFD);

  final rects = <Rect>[
    Rect.fromLTWH(cx - 140, h * 0.38, 22, h * 0.56),
    Rect.fromLTWH(cx - 114, h * 0.28, 26, h * 0.66),
    Rect.fromLTWH(cx - 84, h * 0.44, 18, h * 0.50),
    Rect.fromLTWH(cx + 68, h * 0.42, 20, h * 0.52),
    Rect.fromLTWH(cx + 92, h * 0.26, 26, h * 0.68),
    Rect.fromLTWH(cx + 122, h * 0.40, 20, h * 0.54),
  ];
  for (final r in rects) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(3)),
      paint,
    );
  }
  canvas.drawOval(
    Rect.fromCenter(center: Offset(cx, h * 0.94), width: 220, height: 10),
    Paint()..color = const Color(0xFFECE4FC),
  );
}

void _drawThreeSparks(Canvas canvas, Offset origin) {
  final spark = Paint()
    ..color = const Color(0xFF6D28D9)
    ..strokeWidth = 2.3
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(origin, origin + const Offset(2, -10), spark);
  canvas.drawLine(
      origin + const Offset(8, 3), origin + const Offset(15, -5), spark);
  canvas.drawLine(
      origin + const Offset(10, 10), origin + const Offset(19, 8), spark);
}

class _VehicleScooterPainter extends CustomPainter {
  const _VehicleScooterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawFaintSkyline(canvas, size);
    final cx = size.width / 2;
    final baseY = size.height * 0.88;

    // Speed lines
    final streak = Paint()
      ..color = const Color(0xFFE7DAFF)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(cx - 95, baseY - 22), Offset(cx - 64, baseY - 22), streak);
    canvas.drawLine(
        Offset(cx - 84, baseY - 12), Offset(cx - 58, baseY - 12), streak);

    // Delivery Box
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 62, baseY - 76, 48, 40),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      boxRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(boxRect.outerRect),
    );
    // White bag mark on box
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 45, baseY - 62, 16, 15),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx - 37, baseY - 62), width: 10, height: 10),
      3.14,
      3.14,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Wheels
    for (final wheelX in [cx - 42, cx + 42]) {
      canvas.drawCircle(
        Offset(wheelX, baseY - 14),
        16,
        Paint()..color = const Color(0xFF2D2440),
      );
      canvas.drawCircle(
        Offset(wheelX, baseY - 14),
        9,
        Paint()..color = const Color(0xFFE2DAF7),
      );
      canvas.drawCircle(
        Offset(wheelX, baseY - 14),
        4,
        Paint()..color = const Color(0xFF7C3AED),
      );
    }

    // Scooter Body
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(cx - 60, baseY - 80, 120, 70));

    final scooterPath = Path()
      ..moveTo(cx - 56, baseY - 22)
      ..quadraticBezierTo(cx - 52, baseY - 40, cx - 14, baseY - 40)
      ..lineTo(cx + 12, baseY - 24)
      ..lineTo(cx + 26, baseY - 72)
      ..lineTo(cx + 38, baseY - 72)
      ..quadraticBezierTo(cx + 56, baseY - 34, cx + 56, baseY - 18)
      ..lineTo(cx + 28, baseY - 16)
      ..lineTo(cx - 56, baseY - 16)
      ..close();
    canvas.drawPath(scooterPath, bodyPaint);

    // Dark Seat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 34, baseY - 44, 34, 9),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF3E3159),
    );

    // Handlebar stem & light
    canvas.drawLine(
      Offset(cx + 31, baseY - 72),
      Offset(cx + 29, baseY - 88),
      Paint()
        ..color = const Color(0xFF6D28D9)
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(cx + 38, baseY - 72),
      6,
      Paint()..color = const Color(0xFFC4B5FD),
    );

    _drawThreeSparks(canvas, Offset(cx + 48, baseY - 94));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DrivingLicenseHeroPainter extends CustomPainter {
  const _DrivingLicenseHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawFaintSkyline(canvas, size);
    final cx = size.width / 2;
    final cy = size.height * 0.54;

    canvas.drawCircle(
      Offset(cx, cy),
      46,
      Paint()..color = const Color(0xFFEDE4FF),
    );

    canvas.save();
    canvas.translate(cx - 58, cy - 36);
    canvas.rotate(-0.07);
    final cardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 114, 72),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      cardRect.shift(const Offset(2, 5)),
      Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.14),
    );
    canvas.drawRRect(cardRect, Paint()..color = Colors.white);

    // Purple top header bar
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, 0, 114, 21),
        topLeft: const Radius.circular(11),
        topRight: const Radius.circular(11),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
        ).createShader(const Rect.fromLTWH(0, 0, 114, 21)),
    );

    final tp = TextPainter(
      text: const TextSpan(
        text: 'DRIVING LICENSE',
        style: TextStyle(
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((114 - tp.width) / 2, 6));

    // Photo box & bars
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, 29, 28, 32),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFF0E8FF),
    );
    canvas.drawCircle(
      const Offset(24, 41),
      5.5,
      Paint()..color = const Color(0xFF9E7CEB),
    );
    canvas.drawArc(
      const Rect.fromLTWH(15, 48, 18, 13),
      3.14,
      3.14,
      true,
      Paint()..color = const Color(0xFF9E7CEB),
    );

    final linePaint = Paint()..color = const Color(0xFFDAD2EC);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(46, 31, 56, 4.5), const Radius.circular(2)),
      linePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(46, 40, 44, 4.5), const Radius.circular(2)),
      linePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(46, 49, 34, 4.5), const Radius.circular(2)),
      linePaint,
    );
    canvas.restore();

    // Purple Shield checkmark badge bottom right
    final sx = cx + 48;
    final sy = cy + 20;
    final shield = Path()
      ..moveTo(sx, sy - 16)
      ..lineTo(sx + 14, sy - 10)
      ..lineTo(sx + 14, sy + 2)
      ..cubicTo(sx + 14, sy + 11, sx + 6, sy + 16, sx, sy + 19)
      ..cubicTo(sx - 6, sy + 16, sx - 14, sy + 11, sx - 14, sy + 2)
      ..lineTo(sx - 14, sy - 10)
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
        ).createShader(Rect.fromCircle(center: Offset(sx, sy), radius: 18)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(sx - 6, sy + 1)
        ..lineTo(sx - 1.5, sy + 5.5)
        ..lineTo(sx + 6.5, sy - 3.5),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    _drawThreeSparks(canvas, Offset(cx + 58, cy - 38));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BankUpiHeroPainter extends CustomPainter {
  const _BankUpiHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawFaintSkyline(canvas, size);
    final cx = size.width / 2;
    final baseY = size.height * 0.88;

    // Classical Bank Building
    final bankRoof = Path()
      ..moveTo(cx - 72, baseY - 46)
      ..lineTo(cx - 26, baseY - 72)
      ..lineTo(cx + 20, baseY - 46)
      ..close();
    canvas.drawPath(
      bankRoof,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
        ).createShader(Rect.fromLTWH(cx - 72, baseY - 72, 92, 26)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 66, baseY - 46, 80, 44),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFEDE6FC),
    );
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 58 + (i * 19), baseY - 42, 8, 34),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFB5A4E4),
      );
    }

    // UPI Phone Card
    canvas.save();
    canvas.translate(cx + 12, baseY - 72);
    canvas.rotate(0.06);
    final phone = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 50, 72),
      const Radius.circular(10),
    );
    canvas.drawRRect(phone, Paint()..color = Colors.white);
    canvas.drawRRect(
      phone,
      Paint()
        ..color = const Color(0xFF8B5CF6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
    final upiTp = TextPainter(
      text: const TextSpan(
        text: 'UPI',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: Color(0xFF4C1D95),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    upiTp.paint(canvas, const Offset(12, 20));
    canvas.restore();

    // Gold Coin + Stack
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 26, baseY - 10 - (i * 7), 28, 6),
          const Radius.circular(3),
        ),
        Paint()
          ..color = i.isEven ? const Color(0xFFF59E0B) : const Color(0xFFFBBF24),
      );
    }
    canvas.drawCircle(
      Offset(cx + 10, baseY - 16),
      15,
      Paint()..color = const Color(0xFFFBBF24),
    );
    canvas.drawCircle(
      Offset(cx + 10, baseY - 16),
      11.5,
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final rTp = TextPainter(
      text: const TextSpan(
        text: '₹',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Color(0xFFB45309),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    rTp.paint(canvas, Offset(cx + 5.5, baseY - 24));

    _drawThreeSparks(canvas, Offset(cx + 66, baseY - 72));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ReviewSubmitHeroPainter extends CustomPainter {
  const _ReviewSubmitHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawFaintSkyline(canvas, size);
    final cx = size.width / 2;
    final baseY = size.height * 0.90;

    // Parcel boxes on left
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 88, baseY - 24, 30, 22),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFFDBA74),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 72, baseY - 40, 22, 18),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFF59E0B),
    );

    // Checklist Clipboard
    canvas.save();
    canvas.translate(cx - 48, baseY - 96);
    canvas.rotate(-0.04);
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 84, 94),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      board,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
        ).createShader(board.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 10, 70, 76),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, -5, 32, 12),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF6D28D9),
    );
    for (int row = 0; row < 3; row++) {
      final y = 20.0 + row * 20;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(14, y, 13, 13), const Radius.circular(3.5)),
        Paint()..color = const Color(0xFF7C3AED),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(33, y + 4, 34, 4.5), const Radius.circular(2)),
        Paint()..color = const Color(0xFFD9D1EB),
      );
    }
    canvas.restore();

    // Emerald Green Shield Checkmark
    final gx = cx + 38;
    final gy = baseY - 68;
    final shield = Path()
      ..moveTo(gx, gy - 17)
      ..lineTo(gx + 15, gy - 11)
      ..lineTo(gx + 15, gy + 2)
      ..cubicTo(gx + 15, gy + 11, gx + 6, gy + 17, gx, gy + 20)
      ..cubicTo(gx - 6, gy + 17, gx - 15, gy + 11, gx - 15, gy + 2)
      ..lineTo(gx - 15, gy - 11)
      ..close();
    canvas.drawPath(
      shield,
      Paint()..color = const Color(0xFF16A34A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(gx - 6, gy + 1)
        ..lineTo(gx - 1.5, gy + 5.5)
        ..lineTo(gx + 6.5, gy - 3.5),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Mini purple scooter bottom right
    canvas.drawCircle(
      Offset(cx + 34, baseY - 9),
      9,
      Paint()..color = const Color(0xFF2D2440),
    );
    canvas.drawCircle(
      Offset(cx + 76, baseY - 9),
      9,
      Paint()..color = const Color(0xFF2D2440),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 28, baseY - 26, 54, 15),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF9333EA),
    );
    canvas.drawLine(
      Offset(cx + 68, baseY - 26),
      Offset(cx + 64, baseY - 42),
      Paint()
        ..color = const Color(0xFF6D28D9)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    _drawThreeSparks(canvas, Offset(cx + 56, baseY - 92));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VerificationSubmittedHeroPainter extends CustomPainter {
  const _VerificationSubmittedHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawFaintSkyline(canvas, size);
    final cx = size.width / 2;
    final baseY = size.height * 0.90;

    // Soft circular lavender halo right behind the seal & scooter
    canvas.drawCircle(
      Offset(cx + 12, baseY - 62),
      56,
      Paint()..color = const Color(0xFFF1E9FE),
    );

    // Tilted purple clipboard holding Rider ID profile card
    canvas.save();
    canvas.translate(cx - 88, baseY - 102);
    canvas.rotate(-0.07);
    final clipRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 108, 92),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      clipRect.shift(const Offset(2, 5)),
      Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.14),
    );
    canvas.drawRRect(
      clipRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(clipRect.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 9, 94, 76),
        const Radius.circular(9),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34, -7, 40, 14),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF6D28D9),
    );
    // Rider profile box & bars
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(14, 21, 32, 34),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFF0E8FF),
    );
    canvas.drawCircle(
      const Offset(30, 33),
      6.5,
      Paint()..color = const Color(0xFF936CE8),
    );
    canvas.drawArc(
      const Rect.fromLTWH(20, 41, 20, 14),
      3.14,
      3.14,
      true,
      Paint()..color = const Color(0xFF936CE8),
    );
    final barPaint = Paint()..color = const Color(0xFFDAD2EC);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(53, 25, 38, 4.5), const Radius.circular(2)),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(53, 35, 32, 4.5), const Radius.circular(2)),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(53, 45, 24, 4.5), const Radius.circular(2)),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 65, 58, 5), const Radius.circular(2.5)),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(14, 74, 42, 5), const Radius.circular(2.5)),
      barPaint,
    );
    canvas.restore();

    // Overlapping scalloped green seal badge with white checkmark
    final sealCenter = Offset(cx - 2, baseY - 102);
    final sealPath = Path();
    const lobes = 10;
    const outerR = 39.0;
    const innerR = 32.5;
    for (int i = 0; i < lobes * 2; i++) {
      final angle = (i * 3.14159265) / lobes;
      final r = i.isEven ? outerR : innerR;
      final px = sealCenter.dx + r * math.cos(angle);
      final py = sealCenter.dy + r * math.sin(angle);
      if (i == 0) {
        sealPath.moveTo(px, py);
      } else {
        final prevAngle = ((i - 1) * 3.14159265) / lobes;
        final midAngle = (prevAngle + angle) / 2;
        final ctrlR = (outerR + innerR) / 2 + 2.5;
        final cxPt = sealCenter.dx + ctrlR * math.cos(midAngle);
        final cyPt = sealCenter.dy + ctrlR * math.sin(midAngle);
        sealPath.quadraticBezierTo(cxPt, cyPt, px, py);
      }
    }
    sealPath.close();

    canvas.drawPath(
      sealPath.shift(const Offset(0, 4)),
      Paint()..color = const Color(0xFF16A34A).withValues(alpha: 0.18),
    );
    canvas.drawPath(
      sealPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: sealCenter, radius: outerR)),
    );
    canvas.drawCircle(
      sealCenter,
      25.5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawPath(
      Path()
        ..moveTo(sealCenter.dx - 12, sealCenter.dy + 1)
        ..lineTo(sealCenter.dx - 3, sealCenter.dy + 10)
        ..lineTo(sealCenter.dx + 14, sealCenter.dy - 9),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 3 green sparks top-right of green seal
    final gSpark = Paint()
      ..color = const Color(0xFF16A34A)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx + 38, baseY - 134),
      Offset(cx + 42, baseY - 146),
      gSpark,
    );
    canvas.drawLine(
      Offset(cx + 46, baseY - 128),
      Offset(cx + 56, baseY - 138),
      gSpark,
    );
    canvas.drawLine(
      Offset(cx + 48, baseY - 118),
      Offset(cx + 60, baseY - 122),
      gSpark,
    );

    // Purple delivery scooter in foreground bottom-right
    final sx = cx + 44;
    // Delivery box
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(sx - 44, baseY - 58, 34, 28),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      boxRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
        ).createShader(boxRect.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(sx - 32, baseY - 48, 12, 11),
        const Radius.circular(2.5),
      ),
      Paint()..color = Colors.white,
    );

    for (final wheelX in [sx - 28, sx + 30]) {
      canvas.drawCircle(
        Offset(wheelX, baseY - 10),
        12,
        Paint()..color = const Color(0xFF2D2440),
      );
      canvas.drawCircle(
        Offset(wheelX, baseY - 10),
        6.5,
        Paint()..color = const Color(0xFFE2DAF7),
      );
    }

    final scoot = Path()
      ..moveTo(sx - 40, baseY - 16)
      ..quadraticBezierTo(sx - 36, baseY - 30, sx - 10, baseY - 30)
      ..lineTo(sx + 8, baseY - 18)
      ..lineTo(sx + 18, baseY - 54)
      ..lineTo(sx + 28, baseY - 54)
      ..quadraticBezierTo(sx + 40, baseY - 26, sx + 40, baseY - 13)
      ..lineTo(sx - 40, baseY - 13)
      ..close();
    canvas.drawPath(
      scoot,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
        ).createShader(Rect.fromLTWH(sx - 40, baseY - 54, 80, 42)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(sx - 24, baseY - 33, 24, 6.5),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF3E3159),
    );
    canvas.drawLine(
      Offset(sx + 22, baseY - 54),
      Offset(sx + 20, baseY - 66),
      Paint()
        ..color = const Color(0xFF6D28D9)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
