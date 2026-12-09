import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Step 2 of 5 Rider Onboarding: Vehicle Details.
class OnboardingVehicleScreen extends ConsumerStatefulWidget {
  const OnboardingVehicleScreen({super.key});

  @override
  ConsumerState<OnboardingVehicleScreen> createState() =>
      _OnboardingVehicleScreenState();
}

class _OnboardingVehicleScreenState
    extends ConsumerState<OnboardingVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _vehicleNumberController;
  late RiderVehicleType _selectedType;
  String? _selectedZone;

  static const List<String> _zones = <String>[
    'Ranchi',
    'New Delhi',
    'Bengaluru',
    'Mumbai',
    'Hyderabad',
  ];

  @override
  void initState() {
    super.initState();
    final existing = ref.read(riderAuthProvider).profile;
    _selectedType = existing?.vehicleType ?? RiderVehicleType.bike;
    _vehicleNumberController =
        TextEditingController(text: existing?.vehicleNumber ?? '');
    if (existing != null && _zones.contains(existing.cityZone)) {
      _selectedZone = existing.cityZone;
    }
  }

  @override
  void dispose() {
    _vehicleNumberController.dispose();
    super.dispose();
  }

  IconData _vehicleIcon(RiderVehicleType type) {
    switch (type) {
      case RiderVehicleType.bike:
        return Icons.two_wheeler_rounded;
      case RiderVehicleType.scooter:
        return Icons.moped_rounded;
      case RiderVehicleType.ev:
        return Icons.electric_scooter_rounded;
      case RiderVehicleType.cycle:
        return Icons.pedal_bike_rounded;
    }
  }

  Future<void> _onContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updated = await ref
        .read(riderAuthProvider.notifier)
        .updateOnboardingStep(
          (current) => current.copyWith(
            vehicleType: _selectedType,
            vehicleNumber: _vehicleNumberController.text.trim().toUpperCase(),
            cityZone: _selectedZone ?? current.cityZone,
          ),
        );
    if (!mounted) return;
    if (updated != null) {
      context.push(RoutePaths.onboardingDocuments);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to save vehicle details'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(riderAuthProvider).isLoading;

    return OnboardingStepScaffold(
      currentStep: 2,
      title: 'Vehicle Details',
      showTitleUnderline: true,
      subtitle: 'Tell us about your delivery vehicle.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const VehicleScooterIllustration(),
            const SizedBox(height: 10),
            const Text.rich(
              TextSpan(
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                children: [
                  TextSpan(text: 'Select Vehicle Type'),
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (int i = 0; i < RiderVehicleType.values.length; i++) ...[
                  Expanded(
                    child: _VehicleChoiceTile(
                      label: RiderVehicleType.values[i].label,
                      icon: _vehicleIcon(RiderVehicleType.values[i]),
                      isSelected: _selectedType == RiderVehicleType.values[i],
                      onTap: () => setState(
                        () => _selectedType = RiderVehicleType.values[i],
                      ),
                    ),
                  ),
                  if (i < RiderVehicleType.values.length - 1)
                    const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 16),
            OnboardingIconFieldRow(
              icon: Icons.directions_bike_outlined,
              label: 'Vehicle Number',
              isRequired: _selectedType != RiderVehicleType.cycle,
              field: TextFormField(
                controller: _vehicleNumberController,
                textCapitalization: TextCapitalization.characters,
                decoration: onboardingFieldDecoration(
                  hintText: 'Enter vehicle number (e.g. JH01AB1234)',
                ),
                validator: (value) {
                  if (_selectedType == RiderVehicleType.cycle) return null;
                  if (value == null || value.trim().length < 5) {
                    return 'Enter valid registration number';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 14),
            OnboardingIconFieldRow(
              icon: Icons.location_on_outlined,
              label: 'Operating City / Zone',
              isRequired: true,
              field: DropdownButtonFormField<String>(
                initialValue: _selectedZone,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textPrimary,
                ),
                decoration: onboardingFieldDecoration(
                  hintText: 'Select your operating zone',
                ),
                hint: const Text(
                  'Select your operating zone',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                items: _zones
                    .map(
                      (z) => DropdownMenuItem<String>(
                        value: z,
                        child: Text(
                          z,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedZone = val),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Select operating zone';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 22),
            OnboardingGradientButton(
              label: 'Continue',
              isLoading: isLoading,
              onPressed: _onContinue,
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleChoiceTile extends StatelessWidget {
  const _VehicleChoiceTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 82,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFF6F0FF) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? AppColors.primary : const Color(0xFFDAD4EA),
                width: isSelected ? 1.6 : 1.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 30,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (isSelected)
            Positioned(
              top: -6,
              right: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
