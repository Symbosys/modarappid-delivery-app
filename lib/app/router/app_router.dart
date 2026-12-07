import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/active_delivery/presentation/screens/active_delivery_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/earnings/presentation/screens/earnings_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_bank_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_documents_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_review_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_vehicle_screen.dart';
import '../../features/onboarding/presentation/screens/pending_verification_screen.dart';
import '../../features/onboarding/presentation/screens/rider_onboarding_screen.dart';
import '../../features/orders/presentation/screens/orders_history_screen.dart';
import '../../features/orders/presentation/screens/trip_details_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/vehicle_kyc_screen.dart';
import '../../features/shell/presentation/screens/delivery_main_shell.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/support/presentation/screens/support_screen.dart';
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
        path: RoutePaths.onboardingVehicle,
        name: RouteNames.onboardingVehicle,
        builder: (context, state) => const OnboardingVehicleScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboardingDocuments,
        name: RouteNames.onboardingDocuments,
        builder: (context, state) => const OnboardingDocumentsScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboardingBank,
        name: RouteNames.onboardingBank,
        builder: (context, state) => const OnboardingBankScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboardingReview,
        name: RouteNames.onboardingReview,
        builder: (context, state) => const OnboardingReviewScreen(),
      ),
      GoRoute(
        path: RoutePaths.kycVerification,
        name: RouteNames.kycVerification,
        builder: (context, state) => const OnboardingDocumentsScreen(),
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
                builder: (context, state) => const OrdersHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.earnings,
                name: RouteNames.earnings,
                builder: (context, state) => const EarningsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (context, state) => const ProfileScreen(),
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
          return ActiveDeliveryScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: RoutePaths.tripDetails,
        name: RouteNames.tripDetails,
        builder: (context, state) {
          final orderId = state.pathParameters['orderId'] ?? '';
          return TripDetailsScreen(orderId: orderId);
        },
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RoutePaths.vehicleKyc,
        name: RouteNames.vehicleKyc,
        builder: (context, state) => const VehicleKycScreen(),
      ),
      GoRoute(
        path: RoutePaths.support,
        name: RouteNames.support,
        builder: (context, state) => const SupportScreen(),
      ),
    ],
  );
}
