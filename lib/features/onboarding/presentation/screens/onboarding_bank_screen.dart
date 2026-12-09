import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/onboarding_step_scaffold.dart';

/// Step 4 of 5 Rider Onboarding: Bank & UPI Details.
class OnboardingBankScreen extends ConsumerStatefulWidget {
  const OnboardingBankScreen({super.key});

  @override
  ConsumerState<OnboardingBankScreen> createState() =>
      _OnboardingBankScreenState();
}

class _OnboardingBankScreenState extends ConsumerState<OnboardingBankScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _holderController;
  late final TextEditingController _accountController;
  late final TextEditingController _ifscController;
  late final TextEditingController _upiController;
  String? _selectedBank;

  static const List<String> _banks = <String>[
    'HDFC Bank',
    'State Bank of India',
    'ICICI Bank',
    'Axis Bank',
    'Kotak Mahindra Bank',
  ];

  @override
  void initState() {
    super.initState();
    final existing = ref.read(riderAuthProvider).profile;
    _holderController = TextEditingController(
      text: existing?.accountHolderName.isNotEmpty == true
          ? existing!.accountHolderName
          : (existing?.name ?? ''),
    );
    _accountController =
        TextEditingController(text: existing?.bankAccountNumber ?? '');
    _ifscController = TextEditingController(text: existing?.ifscCode ?? '');
    _upiController = TextEditingController(text: existing?.upiId ?? '');
    if (existing != null && _banks.contains(existing.bankName)) {
      _selectedBank = existing.bankName;
    }
  }

  @override
  void dispose() {
    _holderController.dispose();
    _accountController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updated = await ref
        .read(riderAuthProvider.notifier)
        .updateOnboardingStep(
          (current) => current.copyWith(
            accountHolderName: _holderController.text.trim(),
            bankAccountNumber: _accountController.text.trim(),
            ifscCode: _ifscController.text.trim().toUpperCase(),
            bankName: _selectedBank ?? 'HDFC Bank',
            upiId: _upiController.text.trim(),
          ),
        );
    if (!mounted) return;
    if (updated != null) {
      context.push(RoutePaths.onboardingReview);
    } else {
      final err = ref.read(riderAuthProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Unable to save bank details'),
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
      currentStep: 4,
      title: 'Bank & UPI Details',
      showTitleUnderline: true,
      subtitle: 'Add your bank account and UPI to receive\nyour earnings.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const BankUpiIllustration(),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE3DDF0)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0E7FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.account_balance_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Bank Account Details',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4C1D95),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OnboardingIconFieldRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Account Holder Name',
                    isRequired: true,
                    field: TextFormField(
                      controller: _holderController,
                      textCapitalization: TextCapitalization.words,
                      decoration: onboardingFieldDecoration(
                        hintText: 'Enter account holder name',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 2) {
                          return 'Enter account holder name';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  OnboardingIconFieldRow(
                    icon: Icons.credit_card_outlined,
                    label: 'Account Number',
                    isRequired: true,
                    field: TextFormField(
                      controller: _accountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: onboardingFieldDecoration(
                        hintText: 'Enter account number',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 6) {
                          return 'Enter valid account number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  OnboardingIconFieldRow(
                    icon: Icons.code_rounded,
                    label: 'IFSC Code',
                    isRequired: true,
                    field: TextFormField(
                      controller: _ifscController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: onboardingFieldDecoration(
                        hintText: 'Enter IFSC code',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 6) {
                          return 'Enter valid IFSC code';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  OnboardingIconFieldRow(
                    icon: Icons.account_balance_outlined,
                    label: 'Bank Name',
                    field: DropdownButtonFormField<String>(
                      initialValue: _selectedBank,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textPrimary,
                      ),
                      decoration: onboardingFieldDecoration(
                        hintText: 'Select bank',
                      ),
                      hint: const Text(
                        'Select bank',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      items: _banks
                          .map(
                            (b) => DropdownMenuItem<String>(
                              value: b,
                              child: Text(
                                b,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setState(() => _selectedBank = val),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE3DDF0)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3ECFF),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Text(
                          'UPI▶',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF4C1D95),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4C1D95),
                            ),
                            children: [
                              TextSpan(text: 'UPI Details '),
                              TextSpan(
                                text: '(Optional)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.smartphone_outlined,
                        color: AppColors.textSecondary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _upiController,
                          decoration: onboardingFieldDecoration(
                            hintText: 'Enter your UPI ID (e.g. name@upi)',
                          ),
                        ),
                      ),
                    ],
                  ),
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
      ),
    );
  }
}
