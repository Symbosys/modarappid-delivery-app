import 'package:flutter/foundation.dart';

/// Central API base URL, Socket endpoint, and `/v1/delivery` path constants.
///
/// Override at build/run time with:
/// `--dart-define=API_BASE_URL=https://api.yourdomain.com/v1`
class DeliveryApiConstants {
  DeliveryApiConstants._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String? _resolvedBaseUrl;

  static bool get hasEnvOverride => _envBaseUrl.trim().isNotEmpty;

  static void setResolvedBaseUrl(String baseUrl) {
    final trimmed = baseUrl.trim();
    if (trimmed.isEmpty) return;
    _resolvedBaseUrl = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  static String get defaultBaseUrl {
    final trimmed = _envBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.endsWith('/')
          ? trimmed.substring(0, trimmed.length - 1)
          : trimmed;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // PC Wi-Fi LAN IP for physical Android devices on the same Wi-Fi;
      // DeliveryDioClient auto-falls back to 127.0.0.1 (USB adb reverse) & 10.0.2.2 (emulator).
      return 'http://192.168.31.106:3000/v1';
    }

    return 'http://localhost:3000/v1';
  }

  static String get activeBaseUrl => _resolvedBaseUrl ?? defaultBaseUrl;

  static const List<String> androidFallbackBaseUrls = <String>[
    'http://127.0.0.1:3000/v1',
    'http://10.0.2.2:3000/v1',
  ];

  /// Derives the root Socket.IO host URL by stripping a trailing `/v1`.
  static String get socketBaseUrl {
    final api = activeBaseUrl;
    if (api.endsWith('/v1')) {
      return api.substring(0, api.length - 3);
    }
    return api;
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Health & Diagnostics
  static const String health = '/delivery/health';

  // Auth & Session
  static const String requestOtp = '/delivery/auth/request-otp';
  static const String verifyOtp = '/delivery/auth/verify-otp';
  static const String refreshToken = '/delivery/auth/refresh';
  static const String logout = '/delivery/auth/logout';

  // Onboarding, Profile & Duty Status
  static const String profile = '/delivery/profile';
  static const String fcmToken = '/delivery/fcm-token';
  static const String onboarding = '/delivery/onboarding';
  static const String kycSubmit = '/delivery/kyc/submit';
  static const String kycStatus = '/delivery/kyc/status';
  static const String kycDemoApprove = '/delivery/kyc/demo-approve';
  static const String dutyToggle = '/delivery/duty-status';
  static const String locationUpdate = '/delivery/location';

  // Dashboard & Orders
  static const String dashboard = '/delivery/dashboard';
  static const String availableOrders = '/delivery/orders/available';
  static const String orders = '/delivery/orders';
  static String orderDetails(String orderId) => '/delivery/orders/$orderId';
  static String acceptOrder(String orderId) =>
      '/delivery/orders/$orderId/accept';
  static String rejectOrder(String orderId) =>
      '/delivery/orders/$orderId/reject';
  static String orderStatus(String orderId) =>
      '/delivery/orders/$orderId/status';

  // Earnings, Wallet & Notifications
  static const String earnings = '/delivery/earnings';
  static const String withdrawPayout = '/delivery/earnings/withdraw';
  static const String notifications = '/delivery/notifications';
  static const String uploadDocument = '/delivery/upload';
}
