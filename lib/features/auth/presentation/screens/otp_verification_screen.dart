import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
import '../../data/models/rider_auth_models.dart';
import '../providers/rider_auth_provider.dart';

/// 6-digit OTP verification screen with 30-second resend countdown timer.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.phoneNumber,
  });

  final String phoneNumber;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _otpController = TextEditingController();
  Timer? _resendTimer;
  int _secondsRemaining = 30;

  @override
  void initState() {
    super.initState();
    _startCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final devOtp = ref.read(riderAuthProvider).devOtp;
      if (devOtp != null && devOtp.isNotEmpty) {
        _showOtpToast(devOtp);
      }
    });
  }

  void _showOtpToast(String? otp, {bool resent = false}) {
    final trimmed = (otp ?? '').trim();
    final message = trimmed.isNotEmpty
        ? '${resent ? 'OTP resent! ' : ''}Your OTP is: $trimmed'
        : (resent ? 'OTP resent successfully' : '');
    if (message.isEmpty) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.online,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 8),
        ),
      );
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  String _formatDisplayPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      return '+91 ${last10.substring(0, 5)} ${last10.substring(5)}';
    }
    return raw;
  }

  Future<void> _onVerify() async {
    final code = _otpController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit OTP'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final profile = await ref.read(riderAuthProvider.notifier).verifyOtp(
          mobileNumber: widget.phoneNumber,
          otp: code,
        );
    if (!mounted) return;

    if (profile == null) {
      final err =
          ref.read(riderAuthProvider).errorMessage ?? 'Invalid OTP entered';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    switch (profile.kycStatus) {
      case RiderKycStatus.verified:
        context.go(RoutePaths.dashboard);
      case RiderKycStatus.pending:
        context.go(RoutePaths.pendingVerification);
      case RiderKycStatus.notSubmitted:
      case RiderKycStatus.rejected:
        context.go(RoutePaths.onboarding);
    }
  }

  Future<void> _onResend() async {
    if (_secondsRemaining > 0) return;
    final ok = await ref
        .read(riderAuthProvider.notifier)
        .requestOtp(widget.phoneNumber);
    if (!mounted) return;
    if (ok) {
      _startCountdown();
      _showOtpToast(ref.read(riderAuthProvider).devOtp, resent: true);
    } else {
      final err =
          ref.read(riderAuthProvider).errorMessage ?? 'Unable to resend OTP';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(riderAuthProvider).isLoading;
    final formattedPhone = _formatDisplayPhone(widget.phoneNumber);
    final formattedTimer = '00:${_secondsRemaining.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
              return const SizedBox.shrink();
            }
            final availablePinRowWidth = math.max(0.0, constraints.maxWidth - 36);
            final pinWidth =
                ((availablePinRowWidth - 40) / 6).clamp(38.0, 48.0);
            final defaultPinTheme = PinTheme(
              width: pinWidth,
              height: 54,
              textStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: const Color(0xFFDAD4EA),
                  width: 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            );
            final focusedPinTheme = defaultPinTheme.copyDecorationWith(
              color: Colors.white,
              border: Border.all(color: AppColors.primary, width: 1.8),
            );

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Align(
                                  alignment: Alignment.topLeft,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        FocusManager.instance.primaryFocus
                                            ?.unfocus();
                                        if (context.canPop()) {
                                          context.pop();
                                        } else {
                                          context.go(RoutePaths.login);
                                        }
                                      },
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3ECFF),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_back_rounded,
                                        color: AppColors.textPrimary,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(top: 10),
                                  child: ModaPartnerBrandLockup(compact: true),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Verify OTP',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Enter the 6-digit OTP sent to',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedPhone,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Pinput(
                            length: 6,
                            controller: _otpController,
                            defaultPinTheme: defaultPinTheme,
                            focusedPinTheme: focusedPinTheme,
                            separatorBuilder: (_) =>
                                const SizedBox(width: 8),
                            keyboardType: TextInputType.number,
                            onCompleted: (_) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) _onVerify();
                              });
                            },
                          ),
                          const SizedBox(height: 22),
                          if (_secondsRemaining > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Resend OTP in  ',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  formattedTimer,
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            )
                          else
                            GestureDetector(
                              onTap: _onResend,
                              child: const Text(
                                'Resend OTP',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          const SizedBox(height: 24),
                          Container(
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF9333EA),
                                  Color(0xFF6D28D9),
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF7C3AED)
                                      .withValues(alpha: 0.28),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: isLoading ? null : _onVerify,
                                child: Center(
                                  child: isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.3,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Verify & Continue',
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Colors.white,
                                              size: 19,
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
                    const _OtpBottomVerificationScene(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OtpBottomVerificationScene extends StatelessWidget {
  const _OtpBottomVerificationScene();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 175,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Centered/left scooter rider artwork without upper pin
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(right: 48),
              child: SizedBox(
                width: 260,
                height: 170,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: 0.74,
                    child: Image.asset(
                      'assets/images/splash_rider.jpg',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Floating purple verification phone with shield checkmark in front right
          const Positioned(
            right: 52,
            bottom: 34,
            child: SizedBox(
              width: 90,
              height: 124,
              child: CustomPaint(painter: _PhoneShieldPainter()),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _OtpBottomWavePainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneShieldPainter extends CustomPainter {
  const _PhoneShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 3 small purple accent sparks above top-right of the phone
    final sparkPaint = Paint()
      ..color = const Color(0xFF6D28D9)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.78, h * 0.08),
      Offset(w * 0.80, h * 0.01),
      sparkPaint,
    );
    canvas.drawLine(
      Offset(w * 0.86, h * 0.12),
      Offset(w * 0.94, h * 0.04),
      sparkPaint,
    );
    canvas.drawLine(
      Offset(w * 0.89, h * 0.19),
      Offset(w * 0.98, h * 0.16),
      sparkPaint,
    );

    // Tilted phone body
    canvas.save();
    canvas.translate(w * 0.08, h * 0.14);
    canvas.rotate(-0.04);
    final phoneRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w * 0.76, h * 0.82),
      const Radius.circular(14),
    );

    canvas.drawRRect(
      phoneRect.shift(const Offset(3, 5)),
      Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.16),
    );

    canvas.drawRRect(
      phoneRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF3ECFF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(phoneRect.outerRect),
    );

    canvas.drawRRect(
      phoneRect,
      Paint()
        ..color = const Color(0xFF9333EA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    final cx = phoneRect.width / 2;
    final cy = phoneRect.height * 0.42;

    // Soft lavender glow ring behind shield
    canvas.drawCircle(
      Offset(cx, cy),
      21,
      Paint()..color = const Color(0xFFEDE4FF),
    );

    // Purple shield badge
    final shieldPath = Path()
      ..moveTo(cx, cy - 15)
      ..lineTo(cx + 13, cy - 9)
      ..lineTo(cx + 13, cy + 2)
      ..cubicTo(cx + 13, cy + 10, cx + 6, cy + 15, cx, cy + 18)
      ..cubicTo(cx - 6, cy + 15, cx - 13, cy + 10, cx - 13, cy + 2)
      ..lineTo(cx - 13, cy - 9)
      ..close();
    canvas.drawPath(
      shieldPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFA855F7), Color(0xFF7C3AED)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 18)),
    );

    // White checkmark inside shield
    final checkPath = Path()
      ..moveTo(cx - 5.5, cy + 1)
      ..lineTo(cx - 1, cy + 5.5)
      ..lineTo(cx + 6.5, cy - 3.5);
    canvas.drawPath(
      checkPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 3 OTP dots below shield
    final dotPaint = Paint()..color = const Color(0xFFA78BFA);
    final dotY = phoneRect.height * 0.78;
    canvas.drawCircle(Offset(cx - 12, dotY), 2.8, dotPaint);
    canvas.drawCircle(Offset(cx, dotY), 2.8, dotPaint);
    canvas.drawCircle(Offset(cx + 12, dotY), 2.8, dotPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OtpBottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wavePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFEBDFFF).withValues(alpha: 0.45),
          const Color(0xFFE3D0FF).withValues(alpha: 0.38),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, h * 0.74, w, h * 0.26));

    final path = Path()
      ..moveTo(0, h * 0.80)
      ..cubicTo(
        w * 0.30,
        h * 0.72,
        w * 0.68,
        h * 0.90,
        w,
        h * 0.78,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
