import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/widgets/uploaded_photo_preview.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Step 1 of 5 Rider Onboarding: Personal Information.
class RiderOnboardingScreen extends ConsumerStatefulWidget {
  const RiderOnboardingScreen({super.key});

  @override
  ConsumerState<RiderOnboardingScreen> createState() =>
      _RiderOnboardingScreenState();
}

class _RiderOnboardingScreenState extends ConsumerState<RiderOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  String? _selectedZone;
  String _avatarPath = '';
  Uint8List? _avatarBytes;
  bool _isUploadingAvatar = false;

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
    _nameController = TextEditingController(text: existing?.name ?? '');
    _emailController = TextEditingController(text: existing?.email ?? '');
    _avatarPath = isUploadedImagePath(existing?.avatar)
        ? existing!.avatar.trim()
        : '';
    if (existing != null &&
        existing.name.trim().isNotEmpty &&
        _zones.contains(existing.cityZone)) {
      _selectedZone = existing.cityZone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String _formatPhoneDisplay(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      return '+91 ${last10.substring(0, 5)} ${last10.substring(5)}';
    }
    return raw.trim().isNotEmpty ? raw : '+91 98765 43210';
  }

  Future<void> _pickFromSource(
    ImageSource source, {
    required String fallbackName,
  }) async {
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (bytes.isNotEmpty) _avatarBytes = bytes;
        _isUploadingAvatar = true;
      });
      final uploaded = await ref
          .read(riderAuthProvider.notifier)
          .uploadPickedFile(
            file,
            fallbackName: fallbackName,
            folder: 'avatar',
            field: 'avatar',
          );
      if (mounted) {
        setState(() {
          _avatarPath = uploaded;
          _isUploadingAvatar = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Profile photo uploaded successfully'),
              backgroundColor: AppColors.online,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } on DeliveryApiException catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(e.message),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _avatarPath = fallbackName;
          _isUploadingAvatar = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Profile photo added'),
              backgroundColor: AppColors.online,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  Future<void> _pickAvatar() async {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Profile Photo',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primary),
                title: const Text('Take Selfie Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromSource(
                    ImageSource.camera,
                    fallbackName: 'rider_selfie.jpg',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromSource(
                    ImageSource.gallery,
                    fallbackName: 'rider_avatar.jpg',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final zone = _selectedZone ?? _zones.first;
    final updated = await ref
        .read(riderAuthProvider.notifier)
        .updateOnboardingStep(
          (current) => current.copyWith(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            cityZone: zone,
            avatar: _avatarPath,
          ),
        );
    if (!mounted) return;
    if (updated != null) {
      context.push(RoutePaths.onboardingVehicle);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to save personal details'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(riderAuthProvider);
    final isLoading = authState.isLoading;
    final formattedPhone =
        _formatPhoneDisplay(authState.profile?.phone ?? '+91 9876543210');

    return OnboardingStepScaffold(
      currentStep: 1,
      title: 'Personal Information',
      subtitle: "Let's set up your rider profile.",
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickAvatar,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0E8FD),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (_avatarPath.isNotEmpty ||
                                      _avatarBytes != null)
                                  ? AppColors.primary.withValues(alpha: 0.35)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: UploadedPhotoThumbnail(
                            bytes: _avatarBytes,
                            imagePath: _avatarPath,
                            width: 92,
                            height: 92,
                            isCircular: true,
                            isUploading: _isUploadingAvatar,
                            fallback: const Center(
                              child: Icon(
                                Icons.person_rounded,
                                size: 56,
                                color: Color(0xFF9C7CE8),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 2,
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isUploadingAvatar
                        ? 'Uploading photo...'
                        : (_avatarPath.isNotEmpty || _avatarBytes != null)
                            ? 'Change Profile Photo'
                            : 'Add Profile Photo',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OnboardingIconFieldRow(
              icon: Icons.person_outline_rounded,
              label: 'Full Name',
              isRequired: true,
              field: TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: onboardingFieldDecoration(
                  hintText: 'Enter your full name',
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Please enter your full name';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),
            OnboardingIconFieldRow(
              icon: Icons.phone_outlined,
              label: 'Mobile Number',
              field: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE9FB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  formattedPhone,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OnboardingIconFieldRow(
              icon: Icons.mail_outline_rounded,
              label: 'Email',
              optionalSuffix: '(Optional)',
              field: TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: onboardingFieldDecoration(
                  hintText: 'Enter your email',
                ),
              ),
            ),
            const SizedBox(height: 12),
            OnboardingIconFieldRow(
              icon: Icons.location_on_outlined,
              label: 'City / Zone',
              isRequired: true,
              field: DropdownButtonFormField<String>(
                initialValue: _selectedZone,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textPrimary,
                ),
                decoration: onboardingFieldDecoration(
                  hintText: 'Select city / zone',
                ),
                hint: const Text(
                  'Select city / zone',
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
                onChanged: (value) => setState(() => _selectedZone = value),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select your city / zone';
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
