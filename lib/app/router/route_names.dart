/// Route paths and names for the ModaRappid Delivery Partner app.
class RoutePaths {
  RoutePaths._();

  static const String splash = '/';
  static const String login = '/login';
  static const String otpVerification = '/otp-verification';
  static const String onboarding = '/onboarding';
  static const String onboardingVehicle = '/onboarding/vehicle';
  static const String onboardingDocuments = '/onboarding/documents';
  static const String onboardingBank = '/onboarding/bank';
  static const String onboardingReview = '/onboarding/review';
  static const String kycVerification = '/onboarding/kyc';
  static const String pendingVerification = '/onboarding/pending';

  // Main Shell Tabs
  static const String dashboard = '/home';
  static const String orders = '/home/orders';
  static const String earnings = '/home/earnings';
  static const String profile = '/home/profile';

  // Standalone Workflows
  static const String activeDelivery = '/delivery/active/:orderId';
  static const String tripDetails = '/orders/:orderId';
  static const String notifications = '/notifications';
  static const String vehicleKyc = '/profile/vehicle-kyc';
  static const String support = '/support';
}

class RouteNames {
  RouteNames._();

  static const String splash = 'splash';
  static const String login = 'login';
  static const String otpVerification = 'otp-verification';
  static const String onboarding = 'onboarding';
  static const String onboardingVehicle = 'onboarding-vehicle';
  static const String onboardingDocuments = 'onboarding-documents';
  static const String onboardingBank = 'onboarding-bank';
  static const String onboardingReview = 'onboarding-review';
  static const String kycVerification = 'kyc-verification';
  static const String pendingVerification = 'pending-verification';

  static const String dashboard = 'dashboard';
  static const String orders = 'orders';
  static const String earnings = 'earnings';
  static const String profile = 'profile';

  static const String activeDelivery = 'active-delivery';
  static const String tripDetails = 'trip-details';
  static const String notifications = 'notifications';
  static const String vehicleKyc = 'vehicle-kyc';
  static const String support = 'support';
}
