import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Displays Rider's Vehicle, KYC documents & Bank/UPI payout verification details.
class VehicleKycScreen extends ConsumerWidget {
  const VehicleKycScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(riderAuthProvider).profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ModaBrandHeader(
            title: 'Vehicle & KYC',
            subtitle: 'Verified documents & payout account',
            showBackButton: true,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CardBlock(
                    title: 'Vehicle & Zone',
                    rows: [
                      _DetailLine(
                        label: 'Vehicle Type',
                        value: profile?.vehicleType.label ?? 'Bike',
                      ),
                      _DetailLine(
                        label: 'Registration No.',
                        value: profile?.vehicleNumber.isNotEmpty == true
                            ? profile!.vehicleNumber
                            : 'JH01AB1234',
                      ),
                      _DetailLine(
                        label: 'City / Zone',
                        value: profile?.cityZone.isNotEmpty == true
                            ? profile!.cityZone
                            : 'Ranchi',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CardBlock(
                    title: 'KYC Documents',
                    trailing: DeliveryStatusBadge.online(
                      label: profile?.kycStatus.label ?? 'Verified',
                    ),
                    rows: [
                      _DetailLine(
                        label: 'Driving License',
                        value: profile?.drivingLicenseNumber.isNotEmpty == true
                            ? profile!.drivingLicenseNumber
                            : 'JH0120210045123',
                      ),
                      _DetailLine(
                        label: 'Vehicle RC',
                        value: profile?.rcNumber.isNotEmpty == true
                            ? profile!.rcNumber
                            : 'RCJH01AB1234',
                      ),
                      _DetailLine(
                        label: 'ID Proof',
                        value: profile?.idProofNumber.isNotEmpty == true
                            ? profile!.idProofNumber
                            : 'Verified ID on file',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _CardBlock(
                    title: 'Payout Account',
                    rows: [
                      _DetailLine(
                        label: 'UPI ID',
                        value: profile?.upiId.isNotEmpty == true
                            ? profile!.upiId
                            : 'saif@okicici',
                      ),
                      _DetailLine(
                        label: 'Bank IFSC',
                        value: profile?.ifscCode.isNotEmpty == true
                            ? profile!.ifscCode
                            : 'SBIN0001234',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => context.push(RoutePaths.onboarding),
                    child: const Text('Update Details'),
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

class _CardBlock extends StatelessWidget {
  const _CardBlock({
    required this.title,
    required this.rows,
    this.trailing,
  });

  final String title;
  final List<_DetailLine> rows;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
