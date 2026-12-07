import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../auth/data/models/rider_auth_models.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';

/// Initial splash screen restoring persisted rider JWT session and KYC state.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.redirectDelay = const Duration(milliseconds: 450)});

  final Duration redirectDelay;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrapSession();
    });
  }

  Future<void> _bootstrapSession() async {
    final authState = await ref.read(riderAuthProvider.notifier).restoreSession();
    if (!mounted) return;

    _navTimer = Timer(widget.redirectDelay, () {
      if (!mounted) return;
      if (!authState.isAuthenticated) {
        context.go(RoutePaths.login);
        return;
      }

      switch (authState.kycStatus) {
        case RiderKycStatus.verified:
          context.go(RoutePaths.dashboard);
        case RiderKycStatus.pending:
          context.go(RoutePaths.pendingVerification);
        case RiderKycStatus.notSubmitted:
        case RiderKycStatus.rejected:
          context.go(RoutePaths.onboarding);
      }
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.delivery_dining_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 18),
                const ModaBrandHeader(showPartnerBadge: true),
                const SizedBox(height: 8),
                const Text(
                  'Deliver Fashion in 30 Minutes',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
