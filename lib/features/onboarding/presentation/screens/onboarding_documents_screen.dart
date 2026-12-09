import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Step 3 of 5 Rider Onboarding: Upload Driving License (Front & Back).
class OnboardingDocumentsScreen extends ConsumerStatefulWidget {
  const OnboardingDocumentsScreen({super.key});

  @override
  ConsumerState<OnboardingDocumentsScreen> createState() =>
      _OnboardingDocumentsScreenState();
}

class _OnboardingDocumentsScreenState
    extends ConsumerState<OnboardingDocumentsScreen> {
  final _picker = ImagePicker();
  String _dlFrontPath = '';
  String _dlBackPath = '';

  @override
  void initState() {
    super.initState();
    final existing = ref.read(riderAuthProvider).profile;
    _dlFrontPath = existing?.dlImagePath ?? '';
    _dlBackPath = existing?.dlBackImagePath ?? '';
  }

  Future<void> _pickPhoto(
    String sideLabel,
    String fallbackName,
    ValueChanged<String> onPicked,
  ) async {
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
              Text(
                'Upload $sideLabel',
                style: const TextStyle(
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
                title: const Text('Take Photo with Camera'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final file =
                        await _picker.pickImage(source: ImageSource.camera);
                    final uploaded = await ref
                        .read(riderAuthProvider.notifier)
                        .uploadPickedFile(
                          file,
                          fallbackName: fallbackName,
                          folder: 'dl',
                        );
                    if (mounted) {
                      onPicked(uploaded);
                    }
                  } catch (_) {
                    if (mounted) onPicked(fallbackName);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final file =
                        await _picker.pickImage(source: ImageSource.gallery);
                    final uploaded = await ref
                        .read(riderAuthProvider.notifier)
                        .uploadPickedFile(
                          file,
                          fallbackName: fallbackName,
                          folder: 'dl',
                        );
                    if (mounted) {
                      onPicked(uploaded);
                    }
                  } catch (_) {
                    if (mounted) onPicked(fallbackName);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.verified_outlined,
                    color: AppColors.online),
                title: const Text('Use Sample Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  onPicked(fallbackName);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onContinue() async {
    if (_dlFrontPath.isEmpty || _dlBackPath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please upload both front and back photos of your Driving License',
          ),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final updated = await ref
        .read(riderAuthProvider.notifier)
        .updateOnboardingStep(
          (current) => current.copyWith(
            dlImagePath: _dlFrontPath,
            dlBackImagePath: _dlBackPath,
            drivingLicenseNumber: current.drivingLicenseNumber.isNotEmpty
                ? current.drivingLicenseNumber
                : 'JH0120210045123',
            rcNumber:
                current.rcNumber.isNotEmpty ? current.rcNumber : 'RCJH01AB1234',
          ),
        );
    if (!mounted) return;
    if (updated != null) {
      context.push(RoutePaths.onboardingBank);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to save Driving License details'),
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
      currentStep: 3,
      title: 'Upload Driving License',
      showTitleUnderline: true,
      subtitle:
          'Upload clear photos of your valid Driving License\n(front and back).',
      child: Column(
        children: [
          const DrivingLicenseIllustration(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DocumentUploadCard(
                  icon: Icons.badge_outlined,
                  title: 'Driving License\n(Front Side)',
                  uploadedName: _dlFrontPath,
                  onTap: () => _pickPhoto(
                    'Driving License (Front Side)',
                    'dl_front.jpg',
                    (name) => setState(() => _dlFrontPath = name),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DocumentUploadCard(
                  icon: Icons.credit_card_outlined,
                  title: 'Driving License\n(Back Side)',
                  uploadedName: _dlBackPath,
                  onTap: () => _pickPhoto(
                    'Driving License (Back Side)',
                    'dl_back.jpg',
                    (name) => setState(() => _dlBackPath = name),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6FC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7E2F2)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary,
                      size: 19,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Photo Guidelines',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4C1D95),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
                _GuidelineItem(text: 'Use original and valid Driving License'),
                SizedBox(height: 6),
                _GuidelineItem(text: 'Ensure the text is clear and readable'),
                SizedBox(height: 6),
                _GuidelineItem(text: 'No blur, glare or cropped images'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OnboardingGradientButton(
            label: 'Continue',
            isLoading: isLoading,
            onPressed: _onContinue,
          ),
        ],
      ),
    );
  }
}

class _DocumentUploadCard extends StatelessWidget {
  const _DocumentUploadCard({
    required this.icon,
    required this.title,
    required this.uploadedName,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String uploadedName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUploaded = uploadedName.isNotEmpty;

    return OnboardingDashedBox(
      borderColor: isUploaded ? AppColors.online : const Color(0xFFC8BCE2),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3ECFF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDED3F5)),
                ),
                child: Icon(
                  isUploaded ? Icons.verified_rounded : icon,
                  color: isUploaded ? AppColors.online : AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isUploaded
                      ? AppColors.onlineSurface
                      : const Color(0xFFF0E7FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isUploaded
                          ? Icons.check_circle_outline_rounded
                          : Icons.photo_camera_rounded,
                      size: 16,
                      color: isUploaded ? AppColors.online : AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        isUploaded ? 'Uploaded' : 'Upload Photo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                              isUploaded ? AppColors.online : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuidelineItem extends StatelessWidget {
  const _GuidelineItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.check_rounded,
            size: 16,
            color: AppColors.online,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
