import 'package:flutter/material.dart';

/// Vector storefront preview card matching the ModaRappid Orders card style:
/// dark fascia marquee with centered store title above a warm-lit boutique window.
class OrderStorefrontThumbnail extends StatelessWidget {
  const OrderStorefrontThumbnail({
    super.key,
    required this.storeName,
    this.width = 96,
    this.height = 56,
  });

  final String storeName;
  final double width;
  final double height;

  String _signageLabel(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'\s+(Store|Boutique|Studio)$', caseSensitive: false), '')
        .trim();
    return cleaned.isEmpty ? 'ModaShop' : cleaned;
  }

  @override
  Widget build(BuildContext context) {
    final label = _signageLabel(storeName);

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _StorefrontFacadePainter(),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: height * 0.38,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorefrontFacadePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Warm sunlit boutique background behind glass windows
    final interiorPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF6D992),
          Color(0xFFE3A857),
          Color(0xFF8C5A2B),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.36, w, h * 0.64));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), interiorPaint);

    // Subtle indoor mannequin / garment silhouettes
    final rackPaint = Paint()..color = const Color(0xFF4A2E19).withValues(alpha: 0.45);
    final highlightPaint = Paint()..color = const Color(0xFFFFF4D2).withValues(alpha: 0.55);
    for (final xFactor in [0.16, 0.38, 0.61, 0.83]) {
      final cx = w * xFactor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.66), width: w * 0.09, height: h * 0.34),
          const Radius.circular(2),
        ),
        rackPaint,
      );
      canvas.drawCircle(
        Offset(cx, h * 0.46),
        h * 0.04,
        highlightPaint,
      );
    }

    // Top dark charcoal storefront fascia board
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.38),
      Paint()..color = const Color(0xFF1F2633),
    );
    canvas.drawLine(
      Offset(0, h * 0.38),
      Offset(w, h * 0.38),
      Paint()
        ..color = const Color(0xFF0F141D)
        ..strokeWidth = 1.4,
    );

    // Window mullions / entrance frame
    final framePaint = Paint()
      ..color = const Color(0xFF282D37)
      ..strokeWidth = 1.6;
    for (final xFactor in [0.25, 0.50, 0.75]) {
      canvas.drawLine(
        Offset(w * xFactor, h * 0.38),
        Offset(w * xFactor, h * 0.94),
        framePaint,
      );
    }

    // Glass reflection sheen
    final glassSheen = Path()
      ..moveTo(w * 0.06, h * 0.40)
      ..lineTo(w * 0.20, h * 0.40)
      ..lineTo(w * 0.12, h * 0.92)
      ..lineTo(w * 0.02, h * 0.92)
      ..close();
    canvas.drawPath(
      glassSheen,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );

    // Sidewalk bottom lip
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.92, w, h * 0.08),
      Paint()..color = const Color(0xFFD6CEC2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Vector mini street map preview with curved purple delivery route from store to home.
class OrderRouteMiniMap extends StatelessWidget {
  const OrderRouteMiniMap({
    super.key,
    this.width = 122,
    this.height = 76,
    this.seed = 0,
  });

  final double width;
  final double height;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE7E2F4)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MiniMapPainter(seed: seed),
              ),
            ),
            // Store origin badge
            Positioned(
              left: width * 0.18,
              top: height * 0.08,
              child: _MapPinCircle(
                icon: Icons.storefront_rounded,
                size: 22,
              ),
            ),
            // Home destination badge
            Positioned(
              right: width * 0.07,
              bottom: height * 0.10,
              child: _MapPinCircle(
                icon: Icons.home_rounded,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPinCircle extends StatelessWidget {
  const _MapPinCircle({
    required this.icon,
    required this.size,
  });

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6D28D9).withValues(alpha: 0.25),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.56, color: Colors.white),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  const _MiniMapPainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft mint park zones
    final parkPaint = Paint()..color = const Color(0xFFDDF3DE);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.04, h * 0.14, w * 0.24, h * 0.34),
        const Radius.circular(6),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.64, h * 0.44, w * 0.32, h * 0.36),
        const Radius.circular(6),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.38, h * 0.08, w * 0.22, h * 0.20),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFE6EBE8),
    );

    // Secondary crisp white streets
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, h * 0.32), Offset(w, h * 0.22), roadPaint);
    canvas.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.58), roadPaint);
    canvas.drawLine(Offset(w * 0.32, 0), Offset(w * 0.44, h), roadPaint);
    canvas.drawLine(Offset(w * 0.72, 0), Offset(w * 0.60, h), roadPaint);

    // Smooth purple route polyline connecting top-left store to bottom-right drop
    final routeShadow = Paint()
      ..color = const Color(0xFF7C3AED).withValues(alpha: 0.20)
      ..strokeWidth = 5.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final routePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final start = Offset(w * 0.27, h * 0.24);
    final end = Offset(w * 0.84, h * 0.74);
    final curveMid = seed.isEven
        ? Offset(w * 0.54, h * 0.40)
        : Offset(w * 0.48, h * 0.56);

    final route = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(w * 0.34, h * 0.46, curveMid.dx, curveMid.dy)
      ..quadraticBezierTo(w * 0.68, h * 0.84, end.dx, end.dy);

    canvas.drawPath(route, routeShadow);
    canvas.drawPath(route, routePaint);
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
