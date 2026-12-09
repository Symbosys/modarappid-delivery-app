import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Step 5 of 5 Rider Onboarding: Review & Submit for Verification.
class OnboardingReviewScreen extends ConsumerWidget {
  const OnboardingReviewScreen({super.key});

  String _formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      return '+91 ${last10.substring(0, 5)} ${last10.substring(5)}';
    }
    return raw.trim().isNotEmpty ? raw : '+91 98765 43210';
  }

  String _maskAccount(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'XXXX1234';
    if (trimmed.length <= 4) return 'XXXX$trimmed';
    return 'XXXX${trimmed.substring(trimmed.length - 4)}';
  }

  Future<void> _onSubmitVerification(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final saved = await ref
        .read(riderAuthProvider.notifier)
        .updateOnboardingStep(
          (current) => current.copyWith(kycStatus: RiderKycStatus.pending),
          submitKyc: true,
        );
    if (!context.mounted) return;
    if (saved != null) {
      context.go(RoutePaths.pendingVerification);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to submit verification details'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(riderAuthProvider);
    final profile = authState.profile;
    final isLoading = authState.isLoading;

    final name =
        profile?.name.trim().isNotEmpty == true ? profile!.name.trim() : 'Saif Alam';
    final phone = _formatPhone(profile?.phone ?? '+91 9876543210');
    final vehicleLabel = profile?.vehicleType.label ?? 'Bike';
    final plate = profile?.vehicleNumber.trim().isNotEmpty == true
        ? profile!.vehicleNumber.trim()
        : (profile?.vehicleType == RiderVehicleType.cycle ? 'No Plate' : 'JH01AB1234');

    final bankName = profile?.bankName.trim().isNotEmpty == true
        ? profile!.bankName.trim()
        : 'HDFC Bank';
    final maskedAccount = _maskAccount(profile?.bankAccountNumber ?? '');
    final upiDisplay =
        profile?.upiId.trim().isNotEmpty == true ? profile!.upiId.trim() : 'Not provided';

    return OnboardingStepScaffold(
      currentStep: 5,
      title: 'Review & Submit',
      showTitleUnderline: true,
      subtitle: 'Please review your details and submit for\nverification.',
      child: Column(
        children: [
          const ReviewSubmitIllustration(),
          const SizedBox(height: 10),
          _ReviewSummaryCard(
            icon: Icons.person_outline_rounded,
            title: 'Personal Information',
            subtitleLines: ['$name  •  $phone'],
            onEdit: () => context.push(RoutePaths.onboarding),
          ),
          const SizedBox(height: 10),
          _ReviewSummaryCard(
            icon: Icons.two_wheeler_outlined,
            title: 'Vehicle Details',
            subtitleLines: ['$vehicleLabel  •  $plate'],
            onEdit: () => context.push(RoutePaths.onboardingVehicle),
          ),
          const SizedBox(height: 10),
          _ReviewSummaryCard(
            icon: Icons.badge_outlined,
            title: 'Documents',
            subtitleLines: const ['Driving License, Vehicle RC'],
            onEdit: () => context.push(RoutePaths.onboardingDocuments),
          ),
          const SizedBox(height: 10),
          _ReviewSummaryCard(
            icon: Icons.account_balance_outlined,
            title: 'Bank & UPI Details',
            subtitleLines: [
              '$bankName  •  A/c: $maskedAccount',
              'UPI: $upiDisplay',
            ],
            onEdit: () => context.push(RoutePaths.onboardingBank),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F4FA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE6E0F2)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Your details will be verified by our team. You'll be notified once your account is approved.",
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OnboardingGradientButton(
            label: 'Submit for Verification',
            leadingIcon: Icons.send_outlined,
            showTrailingArrow: false,
            isLoading: isLoading,
            onPressed: () => _onSubmitVerification(context, ref),
          ),
        ],
      ),
    );
  }
}

class _ReviewSummaryCard extends StatelessWidget {
  const _ReviewSummaryCard({
    required this.icon,
    required this.title,
    required this.subtitleLines,
    required this.onEdit,
  });

  final IconData icon;
  final String title;
  final List<String> subtitleLines;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5DFF2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF2EAFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 22,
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
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                for (final line in subtitleLines)
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onEdit,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 3),
                  Text(
                    'Edit',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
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
