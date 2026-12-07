import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Step 1 of Rider Onboarding: Personal Info, Zone & Vehicle Details.
class RiderOnboardingScreen extends ConsumerStatefulWidget {
  const RiderOnboardingScreen({super.key});

  @override
  ConsumerState<RiderOnboardingScreen> createState() =>
      _RiderOnboardingScreenState();
}

class _RiderOnboardingScreenState extends ConsumerState<RiderOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _vehicleNumberController;

  static const List<String> _zones = <String>[
    'Ranchi',
    'New Delhi',
    'Bengaluru',
    'Mumbai',
    'Hyderabad',
  ];

  late String _selectedZone;
  late RiderVehicleType _selectedVehicleType;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(riderAuthProvider).profile;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _vehicleNumberController =
        TextEditingController(text: existing?.vehicleNumber ?? '');
    _selectedZone = (existing != null && _zones.contains(existing.cityZone))
        ? existing.cityZone
        : _zones.first;
    _selectedVehicleType = existing?.vehicleType ?? RiderVehicleType.bike;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _vehicleNumberController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updated = await ref
        .read(riderAuthProvider.notifier)
        .savePersonalAndVehicle(
          fullName: _nameController.text,
          cityZone: _selectedZone,
          vehicleType: _selectedVehicleType,
          vehicleNumber: _vehicleNumberController.text,
        );
    if (!mounted) return;
    if (updated != null) {
      context.push(RoutePaths.kycVerification);
    }
  }

  IconData _vehicleIcon(RiderVehicleType type) {
    switch (type) {
      case RiderVehicleType.bike:
        return Icons.two_wheeler_rounded;
      case RiderVehicleType.scooter:
        return Icons.electric_moped_rounded;
      case RiderVehicleType.ev:
        return Icons.electric_scooter_rounded;
      case RiderVehicleType.cycle:
        return Icons.pedal_bike_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(riderAuthProvider).isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ModaBrandHeader(
            title: 'Rider Onboarding',
            subtitle: 'Step 1 of 2 • Personal & Vehicle Details',
            showBackButton: Navigator.canPop(context),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const LinearProgressIndicator(
                value: 0.5,
                minHeight: 6,
                backgroundColor: AppColors.lavenderSurface,
                color: AppColors.primary,
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel(Icons.person_outline_rounded, 'Full Name'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Enter your full name as per ID',
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Please enter your full name'
                          : null,
                    ),
                    const SizedBox(height: 18),
                    _buildLabel(Icons.location_on_outlined, 'Delivery City / Zone'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _zones.map((zone) {
                        final selected = zone == _selectedZone;
                        return ChoiceChip(
                          label: Text(zone),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _selectedZone = zone),
                          backgroundColor: Colors.white,
                          selectedColor: AppColors.primary,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primary
                                : const Color(0xFFD1D5DB),
                          ),
                          labelStyle: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.textPrimary,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    _buildLabel(Icons.two_wheeler_rounded, 'Vehicle Type'),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 2.6,
                      children: RiderVehicleType.values.map((type) {
                        final selected = type == _selectedVehicleType;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedVehicleType = type),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.lavenderSurface
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : const Color(0xFFD1D5DB),
                                width: selected ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _vehicleIcon(type),
                                  size: 20,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  type.label,
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    _buildLabel(
                      Icons.confirmation_number_outlined,
                      _selectedVehicleType == RiderVehicleType.cycle
                          ? 'Vehicle ID (Optional for Cycle)'
                          : 'Vehicle Registration Number',
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _vehicleNumberController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'e.g. JH01AB1234',
                      ),
                      validator: (v) {
                        if (_selectedVehicleType == RiderVehicleType.cycle) {
                          return null;
                        }
                        final cleaned = (v ?? '').trim();
                        if (cleaned.length < 6) {
                          return 'Enter a valid vehicle registration number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 26),
                    ElevatedButton(
                      onPressed: isLoading ? null : _onContinue,
                      child: isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.3,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Continue to KYC'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
