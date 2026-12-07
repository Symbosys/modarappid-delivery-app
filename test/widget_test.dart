import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:delivery_app/app/app.dart';
import 'package:delivery_app/app/router/app_router.dart';
import 'package:delivery_app/app/router/route_names.dart';
import 'package:delivery_app/core/constants/delivery_api_constants.dart';
import 'package:delivery_app/core/network/delivery_dio_client.dart';
import 'package:delivery_app/core/providers/delivery_core_providers.dart';
import 'package:delivery_app/core/services/delivery_storage_service.dart';
import 'package:delivery_app/core/services/location_tracking_service.dart';
import 'package:delivery_app/core/services/socket_tracking_service.dart';
import 'package:delivery_app/core/widgets/status_badge.dart';
import 'package:delivery_app/features/auth/data/delivery_auth_repository.dart';
import 'package:delivery_app/features/auth/data/models/rider_auth_models.dart';
import 'package:delivery_app/features/auth/presentation/providers/rider_auth_provider.dart';
import 'package:delivery_app/features/dashboard/data/delivery_dashboard_repository.dart';
import 'package:delivery_app/features/dashboard/data/models/delivery_order_models.dart';
import 'package:delivery_app/features/dashboard/presentation/providers/delivery_dashboard_provider.dart';

class _StubDeliveryStorageService extends DeliveryStorageService {
  bool _isOnline = false;
  String? _accessToken;

  @override
  Future<void> init() async {}

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
  }

  @override
  Future<bool> getIsOnline() async => _isOnline;

  @override
  Future<void> saveRiderMeta({
    String? riderId,
    String? name,
    String? phone,
    String? vehicleNumber,
    String? kycStatus,
    bool? isOnline,
  }) async {
    if (isOnline != null) _isOnline = isOnline;
  }
}

class _StubLocationTrackingService extends LocationTrackingService {
  const _StubLocationTrackingService();

  @override
  Future<bool> ensureLocationPermission() async => false;
}

class _StubSocketTrackingService extends SocketTrackingService {
  @override
  void connect({String? authToken}) {}

  @override
  void joinOrderRoom(String orderId) {}

  @override
  void disconnect() {}
}

class _FakeDeliveryDashboardRepository extends DeliveryDashboardRepository {
  _FakeDeliveryDashboardRepository()
      : super(
          dioClient: DeliveryDioClient(
            storageService: DeliveryStorageService(),
          ),
          storageService: DeliveryStorageService(),
        );

  bool isOnline = false;

  @override
  Future<RiderDashboardSummary> fetchDashboard() async {
    return RiderDashboardSummary(
      todayEarnings: 640,
      tripsCompleted: 8,
      onlineHours: 4.5,
      acceptanceRate: 96,
      availableOrders: DeliveryDashboardRepository.sampleAvailableOrders(),
      incomingRequest: DeliveryDashboardRepository.sampleIncomingRequest(),
    );
  }

  @override
  Future<bool> setDutyStatus(bool nextOnline) async {
    isOnline = nextOnline;
    return isOnline;
  }

  @override
  Future<void> sendRiderLocation({
    required double latitude,
    required double longitude,
  }) async {}

  @override
  Future<DeliveryOrderTask> acceptOrder(DeliveryOrderTask order) async {
    return order.copyWith(stage: DeliveryOrderStage.partnerAssigned);
  }

  @override
  Future<void> rejectOrder(String orderId) async {}
}

class _FakeDeliveryAuthRepository extends DeliveryAuthRepository {
  _FakeDeliveryAuthRepository({
    this.initialProfile,
  }) : super(
          dioClient: DeliveryDioClient(
            storageService: DeliveryStorageService(),
          ),
          storageService: DeliveryStorageService(),
        );

  RiderProfile? initialProfile;

  @override
  Future<RiderProfile?> restoreSession() async => initialProfile;

  @override
  Future<void> requestOtp(String mobileNumber) async {}

  @override
  Future<RiderProfile> verifyOtp({
    required String mobileNumber,
    required String otp,
  }) async {
    initialProfile = RiderProfile(
      id: 'rider_test_1',
      name: initialProfile?.name ?? '',
      phone: mobileNumber,
      kycStatus: initialProfile?.kycStatus ?? RiderKycStatus.notSubmitted,
    );
    return initialProfile!;
  }

  @override
  Future<RiderProfile> saveOnboardingStep(RiderProfile profile) async {
    initialProfile = profile;
    return profile;
  }

  @override
  Future<RiderProfile> submitKyc(RiderProfile profile) async {
    initialProfile = profile.copyWith(kycStatus: RiderKycStatus.pending);
    return initialProfile!;
  }

  @override
  Future<RiderProfile> refreshStatus(RiderProfile current) async => current;

  @override
  Future<RiderProfile> approveDemoVerification(RiderProfile current) async {
    initialProfile = current.copyWith(kycStatus: RiderKycStatus.verified);
    return initialProfile!;
  }

  @override
  Future<void> logout() async {
    initialProfile = null;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Phase 1 — Delivery App Core Foundation Tests', () {
    testWidgets('DeliveryApp boots into ModaRappid Delivery Partner shell',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryInitialRouteProvider
                .overrideWithValue(RoutePaths.dashboard),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Delivery Partner'), findsOneWidget);
      expect(find.text('Rider Duty Home'), findsOneWidget);
      expect(find.text("Today's Performance"), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Orders'), findsOneWidget);
      expect(find.text('Earnings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('Bottom navigation switches cleanly across all 4 shell tabs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryInitialRouteProvider
                .overrideWithValue(RoutePaths.dashboard),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('My Trips'), findsNWidgets(2));

      await tester.tap(find.text('Earnings'));
      await tester.pumpAndSettle();
      expect(find.text('Earnings & Payouts'), findsNWidgets(2));

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Rider Profile'), findsNWidgets(2));

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Rider Duty Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DeliveryStatusBadge renders Online, Offline, and COD pills',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                DeliveryStatusBadge.online(),
                DeliveryStatusBadge.offline(),
                DeliveryStatusBadge.cod(label: 'COD ₹1,199'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Online'), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('COD ₹1,199'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('Core Riverpod providers and API constants initialize cleanly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final storage = container.read(deliveryStorageServiceProvider);
      final dioClient = container.read(deliveryDioClientProvider);
      final locationService = container.read(locationTrackingServiceProvider);
      final socketService = container.read(socketTrackingServiceProvider);

      expect(storage, isNotNull);
      expect(dioClient.baseUrl, DeliveryApiConstants.defaultBaseUrl);
      expect(locationService, isNotNull);
      expect(socketService.isConnected, isFalse);
      expect(DeliveryApiConstants.acceptOrder('ord_1'),
          '/delivery/orders/ord_1/accept');
    });
  });

  group('Phase 2 — Splash, OTP Auth & Onboarding/KYC Tests', () {
    testWidgets(
        'SplashScreen routes unauthenticated rider to LoginScreen cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = _FakeDeliveryAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryAuthRepositoryProvider.overrideWithValue(fakeRepo),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Partner Sign In'), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);
    });

    testWidgets(
        'SplashScreen routes verified rider directly to Rider Duty Home',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = _FakeDeliveryAuthRepository(
        initialProfile: const RiderProfile(
          id: 'rider_verified_1',
          name: 'Md Saif',
          phone: '+91 9876543210',
          vehicleNumber: 'JH01AB1234',
          kycStatus: RiderKycStatus.verified,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryAuthRepositoryProvider.overrideWithValue(fakeRepo),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );

      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rider Duty Home'), findsOneWidget);
    });

    testWidgets(
        'Full Phase 2 journey: Login -> OTP -> Onboarding -> KYC -> Pending -> Approved Home',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = _FakeDeliveryAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryAuthRepositoryProvider.overrideWithValue(fakeRepo),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
            deliveryInitialRouteProvider.overrideWithValue(RoutePaths.login),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Login validation & valid phone entry
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid 10-digit mobile number'),
          findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, '9876543210');
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      // 2. OTP screen with Pinput & countdown timer
      expect(find.text('Verify OTP'), findsOneWidget);
      expect(find.textContaining('Resend in'), findsOneWidget);
      await tester.enterText(find.byType(Pinput), '123456');
      await tester.pumpAndSettle();

      // 3. Step 1 Onboarding (Personal & Vehicle)
      expect(find.text('Rider Onboarding'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'Md Saif');
      await tester.tap(find.text('Scooter'));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).at(1), 'JH01AB1234');
      await tester.ensureVisible(find.text('Continue to KYC'));
      await tester.tap(find.text('Continue to KYC'));
      await tester.pumpAndSettle();

      // 4. Step 2 KYC & Payout Setup
      expect(find.text('KYC & Payout Setup'), findsOneWidget);
      final kycFields = find.byType(TextFormField);
      await tester.enterText(kycFields.at(0), 'JH0120210045123');
      await tester.enterText(kycFields.at(1), 'RCJH01AB1234');
      await tester.enterText(kycFields.at(2), 'ABCDE1234F');
      await tester.enterText(kycFields.at(5), 'saif@okicici');
      await tester.ensureVisible(find.text('Submit for Verification'));
      await tester.tap(find.text('Submit for Verification'));
      await tester.pumpAndSettle();

      // 5. Pending Verification -> Approve & Preview Rider Home
      expect(find.text('Verification Status'), findsOneWidget);
      expect(find.text('KYC Under Review'), findsOneWidget);
      await tester.ensureVisible(find.text('Approve & Preview Rider Home'));
      await tester.tap(find.text('Approve & Preview Rider Home'));
      await tester.pumpAndSettle();

      expect(find.text('Rider Duty Home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Phase 3 — Duty Dashboard, Incoming Request & Mini-Banner Tests', () {
    testWidgets(
        'Rider goes Online, rejects first incoming request, pings & accepts order with Mini-Banner',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 920 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryInitialRouteProvider
                .overrideWithValue(RoutePaths.dashboard),
            deliveryStorageServiceProvider
                .overrideWithValue(_StubDeliveryStorageService()),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Offline
      expect(find.text("You're Currently Offline"), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);

      // Go Online
      await tester.tap(find.text('Go Online'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();

      expect(find.text('Online'), findsOneWidget);
      expect(find.text('NEW REQUEST'), findsOneWidget);
      expect(find.text('PICKUP • StyleHub Boutique'), findsOneWidget);
      expect(find.text('COD ₹1199'), findsOneWidget);

      // Reject incoming request -> updates acceptance rate to 95%
      await tester.ensureVisible(find.text('Reject'));
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(find.text('NEW REQUEST'), findsNothing);
      expect(find.text('95%'), findsOneWidget);

      // Ping Order -> Accept Order
      await tester.ensureVisible(find.text('Ping Order'));
      await tester.tap(find.text('Ping Order'));
      await tester.pump();
      expect(find.text('NEW REQUEST'), findsOneWidget);

      await tester.ensureVisible(find.text('Accept Order'));
      await tester.tap(find.text('Accept Order'));
      await tester.pumpAndSettle();

      // Navigated to Active Delivery route; navigate back to Home to verify mini-banner
      expect(find.text('Active Delivery'), findsWidgets);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Head to Store • #MODAR-90421'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
