import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Vibrant purple hero banner ("Deliver Fashion Within 30 Minutes") with
/// custom scooter rider + 30 Min stopwatch vector art and 3 dot indicators.
class DashboardPromoBanner extends StatelessWidget {
  const DashboardPromoBanner({
    super.key,
    required this.onStartDelivering,
  });

  final VoidCallback onStartDelivering;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5B18B8), Color(0xFF7E3AF2), Color(0xFFA855F7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6D28D9).withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              const Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 175,
                child: IgnorePointer(
                  child: CustomPaint(painter: _BannerRiderArtworkPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 148, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                          color: Colors.white,
                        ),
                        children: [
                          TextSpan(text: 'Deliver Fashion\nWithin '),
                          TextSpan(
                            text: '30 Minutes',
                            style: TextStyle(color: Color(0xFFFACC15)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Pick • Deliver • Earn More',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: onStartDelivering,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7.5,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Start Delivering',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7.5,
              height: 7.5,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6.5,
              height: 6.5,
              decoration: const BoxDecoration(
                color: Color(0xFFE2D8FA),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6.5,
              height: 6.5,
              decoration: const BoxDecoration(
                color: Color(0xFFE2D8FA),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BannerRiderArtworkPainter extends CustomPainter {
  const _BannerRiderArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft translucent skyline behind scooter
    final skylinePaint = Paint()..color = Colors.white.withValues(alpha: 0.14);
    for (final rect in [
      Rect.fromLTWH(w * 0.04, h * 0.45, 16, h * 0.55),
      Rect.fromLTWH(w * 0.16, h * 0.34, 20, h * 0.66),
      Rect.fromLTWH(w * 0.34, h * 0.50, 14, h * 0.50),
      Rect.fromLTWH(w * 0.72, h * 0.42, 18, h * 0.58),
      Rect.fromLTWH(w * 0.86, h * 0.32, 16, h * 0.68),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        skylinePaint,
      );
    }

    // Ground platform glow
    canvas.drawOval(
      Rect.fromLTWH(w * 0.08, h * 0.84, w * 0.82, 14),
      Paint()..color = const Color(0xFF4C1D95).withValues(alpha: 0.28),
    );

    // "30 Min" stopwatch top right
    final watchCenter = Offset(w * 0.79, h * 0.28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: watchCenter.translate(0, -24), width: 10, height: 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF7C3AED),
    );
    canvas.drawCircle(watchCenter, 22, Paint()..color = const Color(0xFF8B5CF6));
    canvas.drawCircle(watchCenter, 18, Paint()..color = Colors.white);
    final tp = TextPainter(
      text: const TextSpan(
        children: [
          TextSpan(
            text: '30\n',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E1B2E),
              height: 0.95,
            ),
          ),
          TextSpan(
            text: 'Min',
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6D28D9),
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(watchCenter.dx - tp.width / 2, watchCenter.dy - tp.height / 2),
    );

    // Scooter + Rider anchored bottom center-left of artwork area
    final cx = w * 0.46;
    final baseY = h * 0.89;

    // Wheels
    for (final wx in [cx - 32, cx + 32]) {
      canvas.drawCircle(
        Offset(wx, baseY - 12),
        12.5,
        Paint()..color = const Color(0xFF1F1633),
      );
      canvas.drawCircle(
        Offset(wx, baseY - 12),
        6.5,
        Paint()..color = const Color(0xFFE5DBFC),
      );
    }

    // Purple top delivery box
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 50, baseY - 58, 32, 26),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      box,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF581C87)],
        ).createShader(box.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 39, baseY - 49, 10, 9),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white,
    );

    // Scooter chassis
    final chassis = Path()
      ..moveTo(cx - 44, baseY - 18)
      ..quadraticBezierTo(cx - 40, baseY - 32, cx - 10, baseY - 32)
      ..lineTo(cx + 8, baseY - 20)
      ..lineTo(cx + 18, baseY - 56)
      ..lineTo(cx + 28, baseY - 56)
      ..quadraticBezierTo(cx + 42, baseY - 28, cx + 42, baseY - 14)
      ..lineTo(cx - 44, baseY - 14)
      ..close();
    canvas.drawPath(
      chassis,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC084FC), Color(0xFF7C3AED)],
        ).createShader(Rect.fromLTWH(cx - 44, baseY - 56, 86, 44)),
    );

    // Rider legs & torso
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 10, baseY - 44, 24, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF2E2346),
    );
    canvas.drawLine(
      Offset(cx + 10, baseY - 40),
      Offset(cx + 6, baseY - 21),
      Paint()
        ..color = const Color(0xFF2E2346)
        ..strokeWidth = 8.5
        ..strokeCap = StrokeCap.round,
    );
    // Rider purple shirt
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 14, baseY - 70, 20, 28),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF9333EA),
    );
    // Rider arm reaching handlebar
    canvas.drawLine(
      Offset(cx - 2, baseY - 62),
      Offset(cx + 19, baseY - 54),
      Paint()
        ..color = const Color(0xFFF3C6A5)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // Rider head + purple helmet
    final head = Offset(cx - 2, baseY - 82);
    canvas.drawCircle(head, 10.5, Paint()..color = const Color(0xFFF3C6A5));
    canvas.drawArc(
      Rect.fromCircle(center: head.translate(-1, -1), radius: 12),
      2.6,
      3.7,
      true,
      Paint()..color = const Color(0xFF7E22CE),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
