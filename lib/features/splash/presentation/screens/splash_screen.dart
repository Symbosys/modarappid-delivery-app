import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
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
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _SplashWaveBackdropPainter()),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxH = constraints.maxHeight;
                final maxW = constraints.maxWidth;
                final illustrationHeight =
                    math.min(math.max(maxH * 0.32, 165.0), 265.0);

                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: maxH),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: maxH * 0.04),
                              const ModaPartnerBrandLockup(compact: false),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: SizedBox(
                              width: math.min(maxW - 32, 340),
                              height: illustrationHeight,
                              child: Image.asset(
                                'assets/images/splash_rider.jpg',
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Deliver Fashion\nFaster with',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  height: 1.18,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const Text(
                                'ModaRappid',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 29,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF6D28D9),
                                  height: 1.15,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 18,
                                    height: 7.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF6D28D9),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Container(
                                    width: 7.5,
                                    height: 7.5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE5DAFD),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Container(
                                    width: 7.5,
                                    height: 7.5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE5DAFD),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: math.max(maxH * 0.03, 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the soft lavender top-right curve & bottom layered lavender wave backdrop.
class _SplashWaveBackdropPainter extends CustomPainter {
  const _SplashWaveBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-right soft lavender curved accent
    final topRightPaint = Paint()
      ..color = const Color(0xFFF3ECFF).withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final topRightPath = Path()
      ..moveTo(w * 0.56, 0)
      ..cubicTo(
        w * 0.54,
        h * 0.13,
        w * 0.77,
        h * 0.19,
        w * 0.90,
        h * 0.25,
      )
      ..quadraticBezierTo(w * 0.97, h * 0.28, w, h * 0.34)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(topRightPath, topRightPaint);

    // Back bottom lavender wave
    final backWavePaint = Paint()
      ..color = const Color(0xFFF1E8FF)
      ..style = PaintingStyle.fill;
    final backWavePath = Path()
      ..moveTo(0, h * 0.905)
      ..cubicTo(
        w * 0.28,
        h * 0.875,
        w * 0.60,
        h * 0.975,
        w,
        h * 0.895,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backWavePath, backWavePaint);

    // Front bottom deeper lavender wave
    final frontWavePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE4D0FF), Color(0xFFDFC7FF)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Rect.fromLTWH(0, h * 0.88, w, h * 0.12));
    final frontWavePath = Path()
      ..moveTo(0, h * 0.945)
      ..cubicTo(
        w * 0.34,
        h * 0.915,
        w * 0.68,
        h * 0.985,
        w,
        h * 0.915,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontWavePath, frontWavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
