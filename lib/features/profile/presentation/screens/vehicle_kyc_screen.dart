import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../providers/delivery_profile_provider.dart';

/// Displays Rider's Vehicle, KYC documents & Bank/UPI payout verification details.
class VehicleKycScreen extends ConsumerStatefulWidget {
  const VehicleKycScreen({super.key});

  @override
  ConsumerState<VehicleKycScreen> createState() => _VehicleKycScreenState();
}

class _VehicleKycScreenState extends ConsumerState<VehicleKycScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(deliveryProfileProvider.notifier).syncProfile();
      }
    });
  }

  void _openEditPayoutAndZoneSheet() {
    final profile = ref.read(riderAuthProvider).profile;
    final zoneController = TextEditingController(
      text: profile?.cityZone.isNotEmpty == true ? profile!.cityZone : 'Ranchi',
    );
    final upiController = TextEditingController(
      text: profile?.upiId.isNotEmpty == true ? profile!.upiId : 'saif@okicici',
    );
    final bankController = TextEditingController(
      text: profile?.bankAccountNumber ?? '',
    );
    final ifscController = TextEditingController(
      text: profile?.ifscCode.isNotEmpty == true ? profile!.ifscCode : 'SBIN0001234',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 18,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Update Zone & Payout Details',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: zoneController,
                decoration: const InputDecoration(
                  labelText: 'Delivery City / Zone',
                  hintText: 'e.g. Ranchi',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: upiController,
                decoration: const InputDecoration(
                  labelText: 'UPI ID',
                  hintText: 'name@bank',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: bankController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Bank Account Number',
                  hintText: 'Optional account number',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: ifscController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Bank IFSC',
                  hintText: 'e.g. SBIN0001234',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () async {
                  final ok = await ref
                      .read(deliveryProfileProvider.notifier)
                      .updatePayoutAndZone(
                        cityZone: zoneController.text,
                        upiId: upiController.text,
                        bankAccountNumber: bankController.text,
                        ifscCode: ifscController.text,
                      );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Zone & payout details updated'
                              : 'Could not save details',
                        ),
                        backgroundColor:
                            ok ? AppColors.online : AppColors.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                  ElevatedButton.icon(
                    onPressed: _openEditPayoutAndZoneSheet,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Zone & Payout'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => context.push(RoutePaths.onboarding),
                    child: const Text('Update Onboarding Info'),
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
