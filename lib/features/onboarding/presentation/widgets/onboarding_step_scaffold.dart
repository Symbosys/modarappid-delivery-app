import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';

/// Shared shell for the 5-step Rider Onboarding flow:
/// Top back button + ModaRappid Partner badge, 5-step horizontal stepper,
/// centered title/subtitle, soft lavender backdrop waves, and scrollable body.
class OnboardingStepScaffold extends StatelessWidget {
  const OnboardingStepScaffold({
    super.key,
    required this.currentStep,
    required this.title,
    required this.subtitle,
    required this.child,
    this.showTitleUnderline = false,
    this.onBackPressed,
  });

  /// Current active step in 1..5.
  final int currentStep;
  final String title;
  final String subtitle;
  final Widget child;
  final bool showTitleUnderline;
  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: ModaOnboardingWavePainter()),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: ModaOnboardingTopBar(onBackPressed: onBackPressed),
                ),
                const SizedBox(height: 8),
                OnboardingStepperBar(currentStep: currentStep),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (showTitleUnderline) ...[
                          const SizedBox(height: 3),
                          Container(
                            width: 96,
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7DAFF),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 16),
                        child,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable 5-step horizontal stepper matching the ModaRappid Onboarding UI:
/// 1: Personal Info, 2: Vehicle, 3: Documents, 4: Bank & UPI, 5: Submit.
class OnboardingStepperBar extends StatelessWidget {
  const OnboardingStepperBar({
    super.key,
    required this.currentStep,
  });

  final int currentStep;

  static const List<String> _labels = <String>[
    'Personal\nInfo',
    'Vehicle',
    'Documents',
    'Bank & UPI',
    'Submit',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (int i = 0; i < 5; i++) ...[
                  _StepCircle(
                    stepNumber: i + 1,
                    isCompleted: (i + 1) < currentStep,
                    isActive: (i + 1) == currentStep,
                  ),
                  if (i < 4)
                    Expanded(
                      child: Container(
                        height: 2,
                        color: (i + 1) < currentStep
                            ? AppColors.primary
                            : const Color(0xFFDAD3EB),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < 5; i++)
                Expanded(
                  child: Center(
                    child: Container(
                      padding: (i + 1) == currentStep && currentStep > 1
                          ? const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            )
                          : EdgeInsets.zero,
                      decoration: (i + 1) == currentStep && currentStep > 1
                          ? BoxDecoration(
                              color: const Color(0xFFF0E7FF),
                              borderRadius: BorderRadius.circular(8),
                            )
                          : null,
                      child: Text(
                        _labels[i],
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10.5,
                          height: 1.15,
                          fontWeight: (i + 1) == currentStep
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: (i + 1) <= currentStep
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepCircle extends StatelessWidget {
  const _StepCircle({
    required this.stepNumber,
    required this.isCompleted,
    required this.isActive,
  });

  final int stepNumber;
  final bool isCompleted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final filled = isCompleted || isActive;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: filled ? AppColors.primary : const Color(0xFFC5BDDD),
          width: 1.4,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: isCompleted
          ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
          : Text(
              '$stepNumber',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: filled ? Colors.white : AppColors.textPrimary,
              ),
            ),
    );
  }
}

/// Gradient full-width CTA button used across Steps 1–5.
class OnboardingGradientButton extends StatelessWidget {
  const OnboardingGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.leadingIcon,
    this.showTrailingArrow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? leadingIcon;
  final bool showTrailingArrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isLoading ? null : onPressed,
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
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leadingIcon != null) ...[
                            Icon(leadingIcon, color: Colors.white, size: 19),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            label,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          if (showTrailingArrow) ...[
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Shared left-icon + labeled input row matching Steps 1, 2, and 4 designs.
class OnboardingIconFieldRow extends StatelessWidget {
  const OnboardingIconFieldRow({
    super.key,
    required this.icon,
    required this.label,
    required this.field,
    this.isRequired = false,
    this.optionalSuffix,
  });

  final IconData icon;
  final String label;
  final Widget field;
  final bool isRequired;
  final String? optionalSuffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 32, right: 12),
          child: Icon(
            icon,
            size: 22,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  children: [
                    TextSpan(text: label),
                    if (isRequired)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    if (optionalSuffix != null)
                      TextSpan(
                        text: ' $optionalSuffix',
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              field,
            ],
          ),
        ),
      ],
    );
  }
}

/// Clean InputDecoration matching all onboarding white/rounded inputs.
InputDecoration onboardingFieldDecoration({
  required String hintText,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      fontFamily: 'Poppins',
      fontSize: 13.5,
      color: AppColors.textMuted,
    ),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD5CEE6), width: 1.15),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.danger, width: 1.15),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
    ),
  );
}

/// Dashed border wrapper matching Step 3 document upload boxes.
class OnboardingDashedBox extends StatelessWidget {
  const OnboardingDashedBox({
    super.key,
    required this.child,
    this.borderColor = const Color(0xFFC8BCE2),
    this.borderRadius = 16,
  });

  final Widget child;
  final Color borderColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: borderColor,
        radius: borderRadius,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 5.0;
    const dashGap = 4.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// Shared top navigation row: soft lavender back square + centered ModaRappid Delivery Partner lockup.
class ModaOnboardingTopBar extends StatelessWidget {
  const ModaOnboardingTopBar({
    super.key,
    this.onBackPressed,
  });

  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onBackPressed ??
              () {
                FocusManager.instance.primaryFocus?.unfocus();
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
        const Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ModaCompactPartnerBrand(),
            ),
          ),
        ),
        const SizedBox(width: 40),
      ],
    );
  }
}

class ModaOnboardingWavePainter extends CustomPainter {
  const ModaOnboardingWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final topRightPaint = Paint()
      ..color = const Color(0xFFF3ECFF).withValues(alpha: 0.78);
    final topRight = Path()
      ..moveTo(w * 0.68, 0)
      ..cubicTo(w * 0.70, h * 0.12, w * 0.88, h * 0.15, w, h * 0.21)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(topRight, topRightPaint);

    final bottomWavePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFEDE3FF).withValues(alpha: 0.65),
          const Color(0xFFE3D0FF).withValues(alpha: 0.58),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.91, w, h * 0.09));
    final bottomWave = Path()
      ..moveTo(0, h * 0.94)
      ..cubicTo(w * 0.34, h * 0.91, w * 0.68, h * 0.98, w, h * 0.925)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(bottomWave, bottomWavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
