import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Displays KYC review timeline and lets riders refresh status or preview approved mode.
class PendingVerificationScreen extends ConsumerWidget {
  const PendingVerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(riderAuthProvider);
    final profile = authState.profile;
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ModaBrandHeader(
            title: 'Verification Status',
            subtitle: 'ModaRappid Partner Screening',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.lavenderSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.lavenderBorder),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.hourglass_top_rounded,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'KYC Under Review',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Our onboarding team is verifying your license, RC, and payout details. Usually takes 2–4 hours.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DeliveryStatusBadge(
                          label: profile?.kycStatus.label ?? 'Under Review',
                          backgroundColor: AppColors.warningSurface,
                          foregroundColor: AppColors.warning,
                          icon: Icons.verified_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Application Progress',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildStepRow(
                          title: 'Phone Number Verified',
                          subtitle: profile?.phone.isNotEmpty == true
                              ? profile!.phone
                              : '+91 Partner Account',
                          isDone: true,
                        ),
                        const SizedBox(height: 10),
                        _buildStepRow(
                          title: 'Vehicle & Zone Submitted',
                          subtitle: profile != null
                              ? '${profile.vehicleType.label} • ${profile.cityZone}'
                              : 'Vehicle & city registered',
                          isDone: true,
                        ),
                        const SizedBox(height: 10),
                        const _StepRowWidget(
                          title: 'KYC & Bank Verification',
                          subtitle: 'Reviewing submitted documents',
                          isDone: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: isLoading
                        ? null
                        : () async {
                            final updated = await ref
                                .read(riderAuthProvider.notifier)
                                .refreshVerificationStatus();
                            if (!context.mounted) return;
                            if (updated?.kycStatus == RiderKycStatus.verified) {
                              context.go(RoutePaths.dashboard);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Verification still in progress'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                    label: const Text('Refresh Status'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () async {
                      await ref
                          .read(riderAuthProvider.notifier)
                          .approveDemoVerification();
                      if (!context.mounted) return;
                      context.go(RoutePaths.dashboard);
                    },
                    child: const Text('Approve & Preview Rider Home'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => context.go(RoutePaths.onboarding),
                        child: const Text(
                          'Edit Details',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await ref.read(riderAuthProvider.notifier).logout();
                          if (!context.mounted) return;
                          context.go(RoutePaths.login);
                        },
                        child: const Text(
                          'Log Out',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow({
    required String title,
    required String subtitle,
    required bool isDone,
  }) {
    return _StepRowWidget(title: title, subtitle: subtitle, isDone: isDone);
  }
}

class _StepRowWidget extends StatelessWidget {
  const _StepRowWidget({
    required this.title,
    required this.subtitle,
    required this.isDone,
  });

  final String title;
  final String subtitle;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isDone ? AppColors.onlineSurface : AppColors.warningSurface,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isDone ? Icons.check_rounded : Icons.schedule_rounded,
            size: 16,
            color: isDone ? AppColors.online : AppColors.warning,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
