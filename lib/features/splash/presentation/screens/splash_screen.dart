import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Initial splash screen restoring persisted rider JWT session and KYC state.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.redirectDelay = const Duration(milliseconds: 450),
  });

  final Duration redirectDelay;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrapSession();
    });
  }

  Future<void> _bootstrapSession() async {
    final authState =
        await ref.read(riderAuthProvider.notifier).restoreSession();
    if (!mounted) return;

    _navTimer = Timer(widget.redirectDelay, () {
      if (!mounted) return;
      if (!authState.isAuthenticated) {
        context.go(RoutePaths.login);
        return;
      }

      switch (authState.kycStatus) {
        case RiderKycStatus.verified:
          context.go(RoutePaths.dashboard);
        case RiderKycStatus.pending:
          context.go(RoutePaths.pendingVerification);
        case RiderKycStatus.notSubmitted:
        case RiderKycStatus.rejected:
          context.go(RoutePaths.onboarding);
      }
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          final maxW = constraints.maxWidth;
          // Guard against Android's initial 0x0 surface frame before layout size resolves.
          if (maxW <= 0 || maxH <= 0) {
            return const SizedBox.shrink();
          }

          final logoSize = math.min(math.max(maxW * 0.34, 96.0), 134.0);

          return Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _SplashBottomArcPainter()),
                ),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: math.max(0.0, maxH - 48)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 28,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(height: math.max(maxH * 0.06, 16)),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: logoSize,
                                height: logoSize,
                                child: const CustomPaint(
                                  painter: _SplashBagLogoPainter(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Moda',
                                      style: TextStyle(color: Color(0xFF0A0A0D)),
                                    ),
                                    TextSpan(
                                      text: 'Rappid',
                                      style: TextStyle(color: Color(0xFF6B00E0)),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Fashion delivered in 30 minutes',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: EdgeInsets.only(
                              top: 24,
                              bottom: math.max(maxH * 0.05, 18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(3, (index) {
                                return Container(
                                  width: 7.5,
                                  height: 7.5,
                                  margin: EdgeInsets.only(
                                    right: index < 2 ? 9 : 0,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF7B1CE8),
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Draws the clean purple shopping bag with speed streaks, top handle & white lightning bolt.
class _SplashBagLogoPainter extends CustomPainter {
  const _SplashBagLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    const purpleDark = Color(0xFF6800DB);
    const purpleBright = Color(0xFF7F12F2);
    final bagPaint = Paint()
      ..shader = const LinearGradient(
        colors: [purpleBright, purpleDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(w * 0.16, h * 0.18, w * 0.78, h * 0.72));

    // Rounded trapezoid shopping bag body (shifted slightly right so streaks fit left)
    final topY = h * 0.27;
    final bottomY = h * 0.89;
    final topLeftX = w * 0.31;
    final topRightX = w * 0.79;
    final bottomLeftX = w * 0.21;
    final bottomRightX = w * 0.89;
    final cr = w * 0.075;

    final bagPath = Path()
      ..moveTo(topLeftX + cr, topY)
      ..lineTo(topRightX - cr, topY)
      ..quadraticBezierTo(topRightX, topY, topRightX + cr * 0.25, topY + cr)
      ..lineTo(bottomRightX - cr * 0.12, bottomY - cr)
      ..quadraticBezierTo(bottomRightX, bottomY, bottomRightX - cr, bottomY)
      ..lineTo(bottomLeftX + cr, bottomY)
      ..quadraticBezierTo(bottomLeftX, bottomY, bottomLeftX + cr * 0.15, bottomY - cr)
      ..lineTo(topLeftX - cr * 0.2, topY + cr)
      ..quadraticBezierTo(topLeftX, topY, topLeftX + cr, topY)
      ..close();

    canvas.drawPath(bagPath, bagPaint);

    // Two white eyelet holes near upper handle attachment points
    final leftEyelet = Offset(w * 0.435, h * 0.335);
    final rightEyelet = Offset(w * 0.665, h * 0.335);
    final eyeletRadius = w * 0.044;
    final whiteFill = Paint()..color = Colors.white;
    canvas.drawCircle(leftEyelet, eyeletRadius, whiteFill);
    canvas.drawCircle(rightEyelet, eyeletRadius, whiteFill);

    // Curved arch handle dipping cleanly into eyelets
    final handlePaint = Paint()
      ..color = purpleBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.068
      ..strokeCap = StrokeCap.round;

    final handlePath = Path()
      ..moveTo(leftEyelet.dx, leftEyelet.dy)
      ..cubicTo(
        leftEyelet.dx,
        h * 0.065,
        rightEyelet.dx,
        h * 0.065,
        rightEyelet.dx,
        rightEyelet.dy,
      );
    canvas.drawPath(handlePath, handlePaint);

    // Three horizontal speed bars along the left edge with crisp white cutout spacing
    void drawStreak(double startX, double endX, double centerY, double barH) {
      final cutoutRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset((startX + endX) / 2, centerY),
          width: (endX - startX) + barH * 0.9,
          height: barH * 1.9,
        ),
        Radius.circular(barH),
      );
      canvas.drawRRect(cutoutRect, whiteFill);

      final barRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset((startX + endX) / 2, centerY),
          width: endX - startX,
          height: barH,
        ),
        Radius.circular(barH / 2),
      );
      canvas.drawRRect(barRect, Paint()..color = purpleBright);
    }

    drawStreak(w * 0.14, w * 0.43, h * 0.43, w * 0.062);
    drawStreak(w * 0.06, w * 0.34, h * 0.56, w * 0.062);
    drawStreak(w * 0.12, w * 0.30, h * 0.69, w * 0.062);

    // Centered crisp white lightning bolt
    final boltPath = Path()
      ..moveTo(w * 0.635, h * 0.39)
      ..lineTo(w * 0.425, h * 0.61)
      ..lineTo(w * 0.545, h * 0.61)
      ..lineTo(w * 0.475, h * 0.805)
      ..lineTo(w * 0.695, h * 0.555)
      ..lineTo(w * 0.575, h * 0.555)
      ..close();
    canvas.drawPath(boltPath, whiteFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Draws the subtle soft lavender U-curve peeking at the bottom corners.
class _SplashBottomArcPainter extends CustomPainter {
  const _SplashBottomArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final arcPaint = Paint()
      ..color = const Color(0xFFF0E6FE)
      ..style = PaintingStyle.fill;

    final arcPath = Path()
      ..moveTo(0, h * 0.905)
      ..quadraticBezierTo(w * 0.24, h * 0.985, w * 0.44, h)
      ..lineTo(0, h)
      ..close()
      ..moveTo(w, h * 0.895)
      ..quadraticBezierTo(w * 0.76, h * 0.985, w * 0.56, h)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(arcPath, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
