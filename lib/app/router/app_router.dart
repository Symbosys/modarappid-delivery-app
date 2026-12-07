import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/moda_brand_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/onboarding/presentation/screens/kyc_verification_screen.dart';
import '../../features/onboarding/presentation/screens/pending_verification_screen.dart';
import '../../features/onboarding/presentation/screens/rider_onboarding_screen.dart';
import '../../features/shell/presentation/screens/delivery_main_shell.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import 'route_names.dart';

final deliveryInitialRouteProvider = Provider<String>((ref) => RoutePaths.splash);

final deliveryRouterProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(deliveryInitialRouteProvider);
  return buildDeliveryRouter(initialLocation: initialLocation);
});

GoRouter buildDeliveryRouter({
  String initialLocation = RoutePaths.splash,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.otpVerification,
        name: RouteNames.otpVerification,
        builder: (context, state) {
          final phone = (state.extra as String?) ?? '+91 9876543210';
          return OtpVerificationScreen(phoneNumber: phone);
        },
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (context, state) => const RiderOnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.kycVerification,
        name: RouteNames.kycVerification,
        builder: (context, state) => const KycVerificationScreen(),
      ),
      GoRoute(
        path: RoutePaths.pendingVerification,
        name: RouteNames.pendingVerification,
        builder: (context, state) => const PendingVerificationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return DeliveryMainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.dashboard,
                name: RouteNames.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.orders,
                name: RouteNames.orders,
                builder: (context, state) => const _TabFoundationView(
                  title: 'My Trips',
                  subtitle: 'Active, completed & cancelled deliveries',
                  icon: Icons.inventory_2_outlined,
                  phaseHint: 'Full orders & trip history UI comes in Phase 4.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.earnings,
                name: RouteNames.earnings,
                builder: (context, state) => const _TabFoundationView(
                  title: 'Earnings & Payouts',
                  subtitle: 'Daily breakdown, incentives & withdrawals',
                  icon: Icons.account_balance_wallet_outlined,
                  phaseHint: 'Full earnings & payout UI comes in Phase 4.',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (context, state) => const _TabFoundationView(
                  title: 'Rider Profile',
                  subtitle: 'Vehicle, KYC documents, support & settings',
                  icon: Icons.person_outline_rounded,
                  phaseHint: 'Full rider profile & KYC screens come in Phase 4.',
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.activeDelivery,
        name: RouteNames.activeDelivery,
        builder: (context, state) {
          final orderId = state.pathParameters['orderId'] ?? '';
          return _PhaseRouteScaffold(
            title: 'Active Delivery',
            subtitle: 'Order #$orderId live delivery workflow (Phase 4)',
            icon: Icons.delivery_dining_rounded,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.tripDetails,
        name: RouteNames.tripDetails,
        builder: (context, state) {
          final orderId = state.pathParameters['orderId'] ?? '';
          return _PhaseRouteScaffold(
            title: 'Trip Details',
            subtitle: 'Breakdown for order #$orderId (Phase 4)',
            icon: Icons.receipt_long_outlined,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) => const _PhaseRouteScaffold(
          title: 'Notifications',
          subtitle: 'Order alerts & payout updates (Phase 4)',
          icon: Icons.notifications_none_rounded,
        ),
      ),
      GoRoute(
        path: RoutePaths.vehicleKyc,
        name: RouteNames.vehicleKyc,
        builder: (context, state) => const _PhaseRouteScaffold(
          title: 'Vehicle & KYC',
          subtitle: 'Verified bike, license & bank details (Phase 4)',
          icon: Icons.badge_outlined,
        ),
      ),
      GoRoute(
        path: RoutePaths.support,
        name: RouteNames.support,
        builder: (context, state) => const _PhaseRouteScaffold(
          title: 'Rider Support & SOS',
          subtitle: '24/7 partner helpline & FAQs (Phase 4)',
          icon: Icons.headset_mic_outlined,
        ),
      ),
    ],
  );
}

class _TabFoundationView extends StatelessWidget {
  const _TabFoundationView({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.phaseHint,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String phaseHint;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ModaBrandHeader(title: title, subtitle: subtitle),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: DeliveryStateCard(
              icon: icon,
              title: title,
              message: phaseHint,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhaseRouteScaffold extends StatelessWidget {
  const _PhaseRouteScaffold({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ModaBrandHeader(
            title: title,
            subtitle: subtitle,
            showBackButton: true,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: DeliveryStateCard(
                icon: icon,
                title: title,
                message: subtitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
