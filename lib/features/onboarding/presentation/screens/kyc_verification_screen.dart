import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/uploaded_photo_preview.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Step 2 of Rider Onboarding: KYC Documents & Payout Bank/UPI Details.
class KycVerificationScreen extends ConsumerStatefulWidget {
  const KycVerificationScreen({super.key});

  @override
  ConsumerState<KycVerificationScreen> createState() =>
      _KycVerificationScreenState();
}

class _KycVerificationScreenState extends ConsumerState<KycVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _dlController;
  late final TextEditingController _rcController;
  late final TextEditingController _idProofController;
  late final TextEditingController _bankController;
  late final TextEditingController _ifscController;
  late final TextEditingController _upiController;

  String _dlImagePath = '';
  String _rcImagePath = '';
  String _idImagePath = '';
  Uint8List? _dlBytes;
  Uint8List? _rcBytes;
  Uint8List? _idBytes;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(riderAuthProvider).profile;
    _dlController =
        TextEditingController(text: existing?.drivingLicenseNumber ?? '');
    _rcController = TextEditingController(text: existing?.rcNumber ?? '');
    _idProofController =
        TextEditingController(text: existing?.idProofNumber ?? '');
    _bankController =
        TextEditingController(text: existing?.bankAccountNumber ?? '');
    _ifscController = TextEditingController(text: existing?.ifscCode ?? '');
    _upiController = TextEditingController(text: existing?.upiId ?? '');
    _dlImagePath = existing?.dlImagePath ?? '';
    _rcImagePath = existing?.rcImagePath ?? '';
    _idImagePath = existing?.idImagePath ?? '';
  }

  @override
  void dispose() {
    _dlController.dispose();
    _rcController.dispose();
    _idProofController.dispose();
    _bankController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  Future<void> _pickFromSource(
    ImageSource source, {
    required String fallbackName,
    required String field,
    required void Function(Uint8List? bytes, String path) onPicked,
  }) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isNotEmpty) {
        onPicked(bytes, '');
      }
      final uploaded = await ref
          .read(riderAuthProvider.notifier)
          .uploadPickedFile(
            file,
            fallbackName: fallbackName,
            folder: 'kyc',
            field: field,
          );
      if (mounted) {
        onPicked(bytes.isNotEmpty ? bytes : null, uploaded);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Document photo uploaded successfully'),
              backgroundColor: AppColors.online,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } on DeliveryApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) onPicked(null, fallbackName);
    }
  }

  Future<void> _pickDocPhoto(
    String docLabel, {
    required String field,
    required void Function(Uint8List? bytes, String path) onPicked,
  }) async {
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
                'Upload $docLabel Photo',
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
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromSource(
                    ImageSource.camera,
                    fallbackName: '${docLabel.toLowerCase()}_cam.jpg',
                    field: field,
                    onPicked: onPicked,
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
                    fallbackName: '${docLabel.toLowerCase()}_doc.jpg',
                    field: field,
                    onPicked: onPicked,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit({required bool asDraft}) async {
    if (!asDraft && !(_formKey.currentState?.validate() ?? false)) return;

    if (!asDraft &&
        _upiController.text.trim().isEmpty &&
        (_bankController.text.trim().isEmpty ||
            _ifscController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Provide Bank Account + IFSC or a UPI ID for payouts'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final saved = await ref.read(riderAuthProvider.notifier).submitKycDocuments(
          drivingLicenseNumber: _dlController.text,
          rcNumber: _rcController.text,
          idProofNumber: _idProofController.text,
          dlImagePath: _dlImagePath,
          rcImagePath: _rcImagePath,
          idImagePath: _idImagePath,
          bankAccountNumber: _bankController.text,
          ifscCode: _ifscController.text,
          upiId: _upiController.text,
          saveAsDraft: asDraft,
        );
    if (!mounted) return;
    if (saved == null) return;

    if (asDraft) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('KYC draft saved'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      context.go(RoutePaths.pendingVerification);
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
            title: 'KYC & Payout Setup',
            subtitle: 'Step 2 of 2 • Verification Documents',
            showBackButton: true,
            onBackPressed: () {
              if (Navigator.canPop(context)) {
                context.pop();
              } else {
                context.go(RoutePaths.onboarding);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: const LinearProgressIndicator(
                value: 1.0,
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
                    _buildSectionTitle('Identity & Vehicle Documents'),
                    const SizedBox(height: 12),
                    _buildDocField(
                      label: 'Driving License Number',
                      hint: 'e.g. JH0120210045123',
                      controller: _dlController,
                      uploadedName: _dlImagePath,
                      previewBytes: _dlBytes,
                      onUploadTap: () => _pickDocPhoto(
                        'Driving License',
                        field: 'dl_front',
                        onPicked: (bytes, path) => setState(() {
                          if (bytes != null) _dlBytes = bytes;
                          if (path.isNotEmpty) _dlImagePath = path;
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildDocField(
                      label: 'Vehicle RC Number',
                      hint: 'e.g. RCJH01AB1234',
                      controller: _rcController,
                      uploadedName: _rcImagePath,
                      previewBytes: _rcBytes,
                      onUploadTap: () => _pickDocPhoto(
                        'Vehicle RC',
                        field: 'rc',
                        onPicked: (bytes, path) => setState(() {
                          if (bytes != null) _rcBytes = bytes;
                          if (path.isNotEmpty) _rcImagePath = path;
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildDocField(
                      label: 'Aadhaar / PAN Number',
                      hint: 'Enter 12-digit Aadhaar or 10-char PAN',
                      controller: _idProofController,
                      uploadedName: _idImagePath,
                      previewBytes: _idBytes,
                      onUploadTap: () => _pickDocPhoto(
                        'Aadhaar / PAN',
                        field: 'id',
                        onPicked: (bytes, path) => setState(() {
                          if (bytes != null) _idBytes = bytes;
                          if (path.isNotEmpty) _idImagePath = path;
                        }),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _buildSectionTitle('Payout Bank / UPI Details'),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _bankController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Bank Account Number',
                        hintText: 'Enter account number',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ifscController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'IFSC Code',
                        hintText: 'e.g. SBIN0001234',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _upiController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'UPI ID',
                        hintText: 'e.g. rider@okicici',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed:
                                isLoading ? null : () => _submit(asDraft: true),
                            child: const Text('Save Draft'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: isLoading
                                ? null
                                : () => _submit(asDraft: false),
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.3,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Submit for Verification'),
                          ),
                        ),
                      ],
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

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _buildDocField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String uploadedName,
    required VoidCallback onUploadTap,
    Uint8List? previewBytes,
  }) {
    final hasFile = uploadedName.trim().isNotEmpty || previewBytes != null;
    final cleanFileName = formatUploadedFileName(uploadedName);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(hintText: hint),
            validator: (v) => (v == null || v.trim().length < 5)
                ? 'Please enter valid $label'
                : null,
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onUploadTap,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: hasFile
                    ? AppColors.onlineSurface
                    : AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasFile
                      ? AppColors.online.withValues(alpha: 0.4)
                      : AppColors.lavenderBorder,
                ),
              ),
              child: Row(
                children: [
                  if (hasFile)
                    UploadedPhotoThumbnail(
                      bytes: previewBytes,
                      imagePath: uploadedName,
                      width: 32,
                      height: 32,
                      borderRadius: 6,
                      fallback: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.online,
                      ),
                    )
                  else
                    const Icon(
                      Icons.upload_file_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasFile
                          ? 'Attached: ${cleanFileName.isNotEmpty ? cleanFileName : 'Photo Uploaded'}'
                          : 'Upload Photo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: hasFile ? AppColors.online : AppColors.primary,
                      ),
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
