import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Displays Verification Submitted confirmation, 3-step review timeline & approval actions.
class PendingVerificationScreen extends ConsumerWidget {
  const PendingVerificationScreen({super.key});

  Future<void> _onNotifyApproval(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final updated = await ref
        .read(riderAuthProvider.notifier)
        .refreshVerificationStatus();
    if (!context.mounted) return;

    if (updated?.kycStatus == RiderKycStatus.verified) {
      context.go(RoutePaths.dashboard);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Approval notifications enabled — we'll alert you as soon as you're approved!",
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onGoToHome(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final approved =
        await ref.read(riderAuthProvider.notifier).approveDemoVerification();
    if (!context.mounted) return;
    if (approved != null) {
      context.go(RoutePaths.dashboard);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to approve verification right now'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(riderAuthProvider).isLoading;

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
                  child: ModaOnboardingTopBar(
                    onBackPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(RoutePaths.onboardingReview);
                      }
                    },
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                    child: Column(
                      children: [
                        const VerificationSubmittedIllustration(),
                        const SizedBox(height: 10),
                        const Text(
                          'Verification Submitted!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Your details have been successfully submitted\nfor verification.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.8,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F2FE),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFE7DFFA),
                            ),
                          ),
                          child: const Column(
                            children: [
                              _TimelineMilestoneRow(
                                state: _MilestoneState.completed,
                                title: 'Details Submitted',
                                subtitle:
                                    'Your documents and information are received.',
                                showBottomConnector: true,
                              ),
                              _TimelineMilestoneRow(
                                state: _MilestoneState.active,
                                title: 'Under Review',
                                subtitle:
                                    'Our team will verify your details within 24–48 hours.',
                                showBottomConnector: true,
                              ),
                              _TimelineMilestoneRow(
                                state: _MilestoneState.upcoming,
                                title: 'Verification Complete',
                                subtitle:
                                    "You'll be notified once your account is approved.",
                                showBottomConnector: false,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        OnboardingGradientButton(
                          label: 'Notify Me on Approval',
                          leadingIcon: Icons.notifications_none_rounded,
                          showTrailingArrow: false,
                          isLoading: isLoading,
                          onPressed: () => _onNotifyApproval(context, ref),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 1.25,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: isLoading
                                  ? null
                                  : () => _onGoToHome(context, ref),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.home_outlined,
                                        color: AppColors.primary,
                                        size: 21,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Go to Home',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF3E1D7A),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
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

enum _MilestoneState { completed, active, upcoming }

class _TimelineMilestoneRow extends StatelessWidget {
  const _TimelineMilestoneRow({
    required this.state,
    required this.title,
    required this.subtitle,
    required this.showBottomConnector,
  });

  final _MilestoneState state;
  final String title;
  final String subtitle;
  final bool showBottomConnector;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                _MilestoneCircle(state: state),
                if (showBottomConnector)
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 3),
                      child: SizedBox(
                        width: 2,
                        child: CustomPaint(
                          painter: _DashedConnectorPainter(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showBottomConnector ? 16 : 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneCircle extends StatelessWidget {
  const _MilestoneCircle({required this.state});

  final _MilestoneState state;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case _MilestoneState.completed:
        return Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: Colors.white,
          ),
        );
      case _MilestoneState.active:
        return Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFEDE4FD),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFC4B0F3),
              width: 1.4,
            ),
          ),
          child: const Icon(
            Icons.schedule_rounded,
            size: 16,
            color: Color(0xFF4C1D95),
          ),
        );
      case _MilestoneState.upcoming:
        return Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFCFC7E3),
              width: 1.4,
            ),
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 15,
            color: Color(0xFFAEA3CA),
          ),
        );
    }
  }
}

class _DashedConnectorPainter extends CustomPainter {
  const _DashedConnectorPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF8B5CF6)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const dash = 4.0;
    const gap = 4.0;
    double y = 0;
    final x = size.width / 2;
    while (y < size.height) {
      final endY = (y + dash).clamp(0.0, size.height);
      canvas.drawLine(Offset(x, y), Offset(x, endY), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
