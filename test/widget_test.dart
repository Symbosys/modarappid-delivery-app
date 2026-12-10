import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:delivery_app/app/app.dart';
import 'package:delivery_app/app/router/app_router.dart';
import 'package:delivery_app/app/router/route_names.dart';
import 'package:delivery_app/core/constants/delivery_api_constants.dart';
import 'package:delivery_app/core/network/delivery_dio_client.dart';
import 'package:delivery_app/core/providers/connectivity_provider.dart';
import 'package:delivery_app/core/providers/delivery_core_providers.dart';
import 'package:delivery_app/core/services/delivery_storage_service.dart';
import 'package:delivery_app/core/services/location_tracking_service.dart';
import 'package:delivery_app/core/services/socket_tracking_service.dart';
import 'package:delivery_app/core/widgets/status_badge.dart';
import 'package:delivery_app/features/auth/data/delivery_auth_repository.dart';
import 'package:delivery_app/features/auth/data/models/rider_auth_models.dart';
import 'package:delivery_app/features/auth/presentation/providers/rider_auth_provider.dart';
import 'package:delivery_app/features/auth/presentation/screens/login_screen.dart';
import 'package:delivery_app/features/auth/presentation/screens/otp_verification_screen.dart';
import 'package:delivery_app/features/dashboard/data/delivery_dashboard_repository.dart';
import 'package:delivery_app/features/dashboard/data/models/delivery_order_models.dart';
import 'package:delivery_app/features/dashboard/presentation/providers/delivery_dashboard_provider.dart';
import 'package:delivery_app/features/earnings/data/delivery_earnings_repository.dart';
import 'package:delivery_app/features/earnings/presentation/providers/delivery_earnings_provider.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/onboarding_bank_screen.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/onboarding_documents_screen.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/onboarding_review_screen.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/onboarding_vehicle_screen.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/pending_verification_screen.dart';
import 'package:delivery_app/features/onboarding/presentation/screens/rider_onboarding_screen.dart';
import 'package:delivery_app/features/orders/data/delivery_orders_repository.dart';
import 'package:delivery_app/features/orders/presentation/providers/delivery_orders_provider.dart';
import 'package:delivery_app/features/profile/data/delivery_profile_repository.dart';
import 'package:delivery_app/features/profile/presentation/providers/delivery_profile_provider.dart';
import 'package:delivery_app/features/splash/presentation/screens/splash_screen.dart';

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

class _FakeDeliveryOrdersRepository extends DeliveryOrdersRepository {
  _FakeDeliveryOrdersRepository()
      : super(
          dioClient: DeliveryDioClient(
            storageService: DeliveryStorageService(),
          ),
        );

  @override
  Future<List<DeliveryOrderTask>> fetchOrders() async =>
      DeliveryOrdersRepository.sampleHistoryOrders();

  @override
  Future<DeliveryOrderTask> updateOrderStatus({
    required DeliveryOrderTask order,
    required DeliveryOrderStage nextStage,
    String? otp,
    String? proofPhotoPath,
  }) async {
    return order.copyWith(stage: nextStage);
  }
}

class _FakeDeliveryEarningsRepository extends DeliveryEarningsRepository {
  _FakeDeliveryEarningsRepository()
      : super(
          dioClient: DeliveryDioClient(
            storageService: DeliveryStorageService(),
          ),
        );

  @override
  Future<EarningsSnapshot> fetchEarnings() async {
    return const EarningsSnapshot(
      walletBalance: 1480,
      todayEarnings: 640,
      weekEarnings: 4320,
      monthEarnings: 16850,
      todayTrips: 8,
      weekTrips: 52,
      monthTrips: 214,
      dailyBars: [420, 580, 610, 490, 720, 860, 640],
      transactions: [
        PayoutTransaction(
          id: 'txn_1',
          title: 'Order #MODAR-90388 Payout',
          subtitle: 'Base ₹60 + Surge ₹10 • Prepaid',
          amount: 70,
          isCredit: true,
          timeLabel: 'Today, 10:34 AM',
        ),
        PayoutTransaction(
          id: 'txn_2',
          title: 'Order #MODAR-90372 Payout',
          subtitle: 'Base ₹70 • COD Settled',
          amount: 70,
          isCredit: true,
          timeLabel: 'Today, 9:43 AM',
        ),
      ],
    );
  }

  @override
  Future<void> withdraw({
    required double amount,
    required String methodLabel,
  }) async {}
}

class _FakeDeliveryProfileRepository extends DeliveryProfileRepository {
  _FakeDeliveryProfileRepository()
      : super(
          dioClient: DeliveryDioClient(
            storageService: DeliveryStorageService(),
          ),
          storageService: DeliveryStorageService(),
        );

  RiderProfile? _stored;

  @override
  Future<RiderProfile> fetchProfile(RiderProfile fallback) async {
    return _stored ?? fallback;
  }

  @override
  Future<RiderProfile> updateProfileDetails({
    required RiderProfile current,
    String? cityZone,
    String? upiId,
    String? bankAccountNumber,
    String? ifscCode,
  }) async {
    _stored = current.copyWith(
      cityZone: cityZone?.trim().isNotEmpty == true
          ? cityZone!.trim()
          : current.cityZone,
      upiId: upiId?.trim().isNotEmpty == true ? upiId!.trim() : current.upiId,
      bankAccountNumber: bankAccountNumber?.trim().isNotEmpty == true
          ? bankAccountNumber!.trim()
          : current.bankAccountNumber,
      ifscCode: ifscCode?.trim().isNotEmpty == true
          ? ifscCode!.trim().toUpperCase()
          : current.ifscCode,
    );
    return _stored!;
  }
}

class _FixedConnectivityNotifier extends ConnectivityNotifier {
  _FixedConnectivityNotifier(bool initialOnline) : super() {
    state = initialOnline;
  }

  @override
  void startListening() {}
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
      expect(find.text("Today's Orders"), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('Start Delivering'), findsOneWidget);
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
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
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
      expect(find.text('My Orders'), findsOneWidget);

      await tester.tap(find.text('Earnings'));
      await tester.pumpAndSettle();
      expect(find.text('My Earnings'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Quick Actions'), findsOneWidget);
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
        'SplashScreen renders ModaRappid wordmark, subtitle, logo and zero overflow across viewports and 0x0 frame',
        (WidgetTester tester) async {
      // Simulate Android's initial 0x0 surface frame before screen dimensions resolve
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryAuthRepositoryProvider
                .overrideWithValue(_FakeDeliveryAuthRepository()),
          ],
          child: const MaterialApp(
            home: SizedBox(
              width: 0,
              height: 0,
              child: SplashScreen(redirectDelay: Duration(hours: 1)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final sizes = <Size>[
        const Size(360 * 2, 720 * 2),
        const Size(390 * 2, 844 * 2),
        const Size(768 * 2, 1024 * 2),
      ];

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deliveryAuthRepositoryProvider
                  .overrideWithValue(_FakeDeliveryAuthRepository()),
            ],
            child: const MaterialApp(
              home: SplashScreen(redirectDelay: Duration(hours: 1)),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('ModaRappid'), findsOneWidget);
        expect(find.text('Fashion delivered in 30 minutes'), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
    });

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
      expect(find.text('Login to Continue'), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);
    });

    testWidgets(
        'LoginScreen renders brand lockup, +91 input, Send OTP, benefits & bottom rider cleanly across viewports',
        (WidgetTester tester) async {
      final sizes = <Size>[
        const Size(360 * 2, 720 * 2),
        const Size(390 * 2, 844 * 2),
        const Size(768 * 2, 1024 * 2),
      ];

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deliveryAuthRepositoryProvider
                  .overrideWithValue(_FakeDeliveryAuthRepository()),
            ],
            child: const MaterialApp(home: LoginScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ModaRappid'), findsOneWidget);
        expect(find.text('Delivery Partner'), findsOneWidget);
        expect(find.text('Login to Continue'), findsOneWidget);
        expect(find.text('+91'), findsOneWidget);
        expect(find.text('Send OTP'), findsOneWidget);
        expect(find.text('Why join ModaRappid?'), findsOneWidget);
        expect(find.text('Earn Daily\nPayouts'), findsOneWidget);
        expect(find.text('Flexible\nDuty Time'), findsOneWidget);
        expect(find.text('Be Your\nOwn Boss'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
    });

    testWidgets(
        'OtpVerificationScreen renders Verify OTP, phone format, Pinput, countdown, CTA & illustration across viewports',
        (WidgetTester tester) async {
      final sizes = <Size>[
        const Size(360 * 2, 720 * 2),
        const Size(390 * 2, 844 * 2),
        const Size(768 * 2, 1024 * 2),
      ];

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deliveryAuthRepositoryProvider
                  .overrideWithValue(_FakeDeliveryAuthRepository()),
            ],
            child: const MaterialApp(
              home: OtpVerificationScreen(phoneNumber: '+91 9876543210'),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('ModaRappid'), findsOneWidget);
        expect(find.text('Delivery Partner'), findsOneWidget);
        expect(find.text('Verify OTP'), findsOneWidget);
        expect(find.text('Enter the 6-digit OTP sent to'), findsOneWidget);
        expect(find.text('+91 98765 43210'), findsOneWidget);
        expect(find.byType(Pinput), findsOneWidget);
        expect(find.text('Resend OTP in  '), findsOneWidget);
        expect(find.text('Verify & Continue'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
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
      expect(find.text('Quick Actions'), findsOneWidget);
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
      expect(find.textContaining('Resend OTP in'), findsOneWidget);
      await tester.enterText(find.byType(Pinput), '123456');
      await tester.pumpAndSettle();

      // 3. Step 1: Personal Information
      expect(find.text('Personal Information'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'Saif Alam');
      final cityDropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(cityDropdown);
      await tester.tap(cityDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ranchi').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // 4. Step 2: Vehicle Details
      expect(find.text('Vehicle Details'), findsOneWidget);
      await tester.tap(find.text('Scooter'));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField).at(0), 'JH01AB1234');
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // 5. Step 3: Upload Driving License (Front & Back)
      expect(find.text('Upload Driving License'), findsOneWidget);
      await tester.ensureVisible(find.text('Upload Photo').first);
      await tester.tap(find.text('Upload Photo').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use Sample Photo'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Upload Photo').first);
      await tester.tap(find.text('Upload Photo').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use Sample Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Uploaded'), findsNWidgets(2));
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // 6. Step 4: Bank & UPI Details
      expect(find.text('Bank & UPI Details'), findsOneWidget);
      final bankFields = find.byType(TextFormField);
      await tester.enterText(bankFields.at(1), '123456789012');
      await tester.enterText(bankFields.at(2), 'HDFC0001234');
      final bankDropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(bankDropdown);
      await tester.tap(bankDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('HDFC Bank').last);
      await tester.pumpAndSettle();
      await tester.enterText(bankFields.at(3), 'saif@upi');
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // 7. Step 5: Review & Submit
      expect(find.text('Review & Submit'), findsOneWidget);
      expect(find.text('Scooter  •  JH01AB1234'), findsOneWidget);
      expect(find.text('UPI: saif@upi'), findsOneWidget);
      await tester.ensureVisible(find.text('Submit for Verification'));
      await tester.tap(find.text('Submit for Verification'));
      await tester.pumpAndSettle();

      // 8. Pending Verification -> Go to Home (Approve & Enter Rider Duty Home)
      expect(find.text('Verification Submitted!'), findsOneWidget);
      expect(find.text('Details Submitted'), findsOneWidget);
      expect(find.text('Under Review'), findsOneWidget);
      expect(find.text('Verification Complete'), findsOneWidget);
      expect(find.text('Notify Me on Approval'), findsOneWidget);
      await tester.ensureVisible(find.text('Go to Home'));
      await tester.tap(find.text('Go to Home'));
      await tester.pumpAndSettle();

      expect(find.text('Quick Actions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'All 5 onboarding stepper screens render cleanly across Compact (360px), Regular (390px) and Tablet (768px) viewports',
        (WidgetTester tester) async {
      final sizes = <Size>[
        const Size(360 * 2, 720 * 2),
        const Size(390 * 2, 844 * 2),
        const Size(768 * 2, 1024 * 2),
      ];
      final screens = <Widget>[
        const RiderOnboardingScreen(),
        const OnboardingVehicleScreen(),
        const OnboardingDocumentsScreen(),
        const OnboardingBankScreen(),
        const OnboardingReviewScreen(),
        const PendingVerificationScreen(),
      ];

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;

        for (final screen in screens) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                deliveryAuthRepositoryProvider.overrideWithValue(
                  _FakeDeliveryAuthRepository(
                    initialProfile: const RiderProfile(
                      id: 'rider_1',
                      name: 'Saif Alam',
                      phone: '+91 9876543210',
                      cityZone: 'Ranchi',
                      vehicleType: RiderVehicleType.bike,
                      vehicleNumber: 'JH01AB1234',
                      bankName: 'HDFC Bank',
                      bankAccountNumber: '9876541234',
                      upiId: 'saif@upi',
                    ),
                  ),
                ),
              ],
              child: MaterialApp(home: screen),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }

      tester.view.resetPhysicalSize();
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

      // Reject incoming request -> remains Online without request card
      await tester.ensureVisible(find.text('Reject'));
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(find.text('NEW REQUEST'), findsNothing);
      expect(find.text("You're Online and Ready to Deliver"), findsOneWidget);

      // Scan Order -> Accept Order
      await tester.ensureVisible(find.text('Scan Order'));
      await tester.tap(find.text('Scan Order'));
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

  group('Phase 4 — Active Delivery, Orders, Earnings & Profile Tests', () {
    testWidgets(
        'Rider completes end-to-end COD delivery workflow from Store to Customer',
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
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Go Online & Accept COD Order #MODAR-90421
      await tester.tap(find.text('Go Online'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.ensureVisible(find.text('Accept Order'));
      await tester.tap(find.text('Accept Order'));
      await tester.pumpAndSettle();

      // Step 2: Enter Vendor Pickup OTP & Arrived at Store
      expect(find.text('Active Delivery'), findsOneWidget);
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), '1122');
      await tester.pump();
      await tester.ensureVisible(find.text('Arrived at Store'));
      await tester.tap(find.text('Arrived at Store'));
      await tester.pumpAndSettle();

      // Step 3: Verify items checklist & Start Out for Delivery
      await tester.ensureVisible(find.text('Essential Hoodie – Beige'));
      await tester.tap(find.text('Essential Hoodie – Beige'));
      await tester.pump();
      await tester.ensureVisible(find.text('Start Out for Delivery'));
      await tester.tap(find.text('Start Out for Delivery'));
      await tester.pumpAndSettle();

      // Step 4: Confirm COD cash collection + Delivery OTP 4829 + Complete
      expect(find.text('Collect Cash: ₹1199'), findsOneWidget);
      await tester.ensureVisible(
        find.text('I have collected ₹1199 cash from customer'),
      );
      await tester.tap(
        find.text('I have collected ₹1199 cash from customer'),
      );
      await tester.pump();

      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), '4829');
      await tester.pump();
      // Drain any transient duty SnackBar and scroll CTA clear of bottom inset.
      await tester.pump(const Duration(seconds: 5));
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -350),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Complete Delivery'));
      await tester.tap(find.text('Complete Delivery'));
      await tester.pumpAndSettle();

      expect(find.text('Delivery Completed!'), findsOneWidget);
      await tester.tap(find.text('Back to Duty Home'));
      await tester.pumpAndSettle();

      // Earnings & trip stats credited cleanly; mini-banner cleared
      expect(find.text('₹720'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('Resume'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Orders History, Trip Details, Earnings Withdraw, Notifications & Profile work cleanly',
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
            deliveryAuthRepositoryProvider.overrideWithValue(
              _FakeDeliveryAuthRepository(
                initialProfile: const RiderProfile(
                  id: 'rider_1',
                  name: 'Saif Rider',
                  phone: '9876543210',
                  cityZone: 'Ranchi',
                  vehicleType: RiderVehicleType.bike,
                  vehicleNumber: 'JH 01 AB 4821',
                  kycStatus: RiderKycStatus.verified,
                ),
              ),
            ),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Notifications screen from top bell icon
      await tester.tap(find.byIcon(Icons.notifications_none_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // 2. Orders History tabs & Trip Details
      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('My Orders'), findsOneWidget);
      expect(find.text('Active (2)'), findsOneWidget);
      expect(find.text('Upcoming (1)'), findsOneWidget);
      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      expect(find.text('#MODAR-90388'), findsOneWidget);
      await tester.tap(find.text('#MODAR-90388'));
      await tester.pumpAndSettle();
      expect(find.text('Trip Details'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // 3. Earnings & Withdrawal Sheet
      await tester.tap(find.text('Earnings'));
      await tester.pumpAndSettle();
      expect(find.text('My Earnings'), findsOneWidget);
      expect(find.text('Earnings Overview'), findsOneWidget);
      expect(find.text('₹1,480'), findsOneWidget);
      await tester.ensureVisible(find.text('Withdraw to Bank'));
      await tester.tap(find.text('Withdraw to Bank'));
      await tester.pumpAndSettle();
      expect(find.text('Withdraw Payout'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '500');
      await tester.pump();
      await tester.tap(find.text('Confirm Withdrawal'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('₹980'), findsOneWidget);

      // 4. Profile -> Documents & Verification, Help & Support, Logout confirmation
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('My Profile'), findsOneWidget);
      await tester.tap(find.text('Documents & Verification'));
      await tester.pumpAndSettle();
      expect(find.text('Vehicle & KYC'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Help & Support'));
      await tester.tap(find.text('Help & Support'));
      await tester.pumpAndSettle();
      expect(find.text('Rider Support & SOS'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Logout'));
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(
        find.text('Are you sure you want to log out from ModaRappid Delivery Partner?'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Phase 5 — Connectivity, Profile Repository, Prepaid Flow & Responsive Tests', () {
    testWidgets(
        'Offline connectivity banner renders cleanly and Vehicle & KYC payout/zone updates persist',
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
            deliveryAuthRepositoryProvider.overrideWithValue(
              _FakeDeliveryAuthRepository(
                initialProfile: const RiderProfile(
                  id: 'rider_1',
                  name: 'Saif Rider',
                  phone: '9876543210',
                  cityZone: 'Ranchi',
                  vehicleType: RiderVehicleType.bike,
                  vehicleNumber: 'JH 01 AB 4821',
                  upiId: 'saif@okicici',
                  ifscCode: 'SBIN0001234',
                  kycStatus: RiderKycStatus.verified,
                ),
              ),
            ),
            deliveryProfileRepositoryProvider
                .overrideWithValue(_FakeDeliveryProfileRepository()),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
            isDeviceOnlineProvider
                .overrideWith((_) => _FixedConnectivityNotifier(false)),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Offline connectivity banner displayed cleanly at top of shell
      expect(
        find.text('No Internet Connection — Waiting to reconnect'),
        findsOneWidget,
      );

      // Navigate Profile -> Documents & Verification -> Edit Zone & Payout
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Documents & Verification'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Edit Zone & Payout'));
      await tester.tap(find.text('Edit Zone & Payout'));
      await tester.pumpAndSettle();
      expect(find.text('Update Zone & Payout Details'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Doranda, Ranchi');
      await tester.enterText(fields.at(1), 'saif@upi');
      await tester.pump();

      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Doranda, Ranchi'), findsOneWidget);
      expect(find.text('saif@upi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Rider accepts Prepaid order from Ready-for-Pickup queue and completes without COD check',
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
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Go Online and dismiss incoming popup by rejecting it, then accept Prepaid #MODAR-90425 from queue
      await tester.tap(find.text('Go Online'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.ensureVisible(find.text('Reject'));
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();

      expect(find.text('Order #MODAR-90425'), findsOneWidget);
      expect(find.text('Pickup: Urban Wear Studio'), findsOneWidget);
      await tester.ensureVisible(find.text('Navigate').at(1));
      await tester.tap(find.text('Navigate').at(1));
      await tester.pumpAndSettle();

      expect(find.text('DROP LEG'), findsNothing);
      expect(find.text('PICKUP LEG'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), '1122');
      await tester.pump();
      await tester.ensureVisible(find.text('Arrived at Store'));
      await tester.tap(find.text('Arrived at Store'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Classic Sneakers – Black/White'));
      await tester.tap(find.text('Classic Sneakers – Black/White'));
      await tester.pump();
      await tester.ensureVisible(find.text('Start Out for Delivery'));
      await tester.tap(find.text('Start Out for Delivery'));
      await tester.pumpAndSettle();

      // Prepaid order skips COD Collect Cash banner cleanly
      expect(find.textContaining('Collect Cash'), findsNothing);
      expect(find.text('DROP LEG'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), '7193');
      await tester.pump(const Duration(seconds: 5));
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -350),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Complete Delivery'));
      await tester.tap(find.text('Complete Delivery'));
      await tester.pumpAndSettle();

      expect(find.text('Delivery Completed!'), findsOneWidget);
      await tester.tap(find.text('Back to Duty Home'));
      await tester.pumpAndSettle();

      expect(find.text('₹725'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Zero overflow across Compact (360px), Regular (390px) and Tablet (768px) viewports',
        (WidgetTester tester) async {
      final sizes = <Size>[
        const Size(360 * 2, 720 * 2),
        const Size(390 * 2, 844 * 2),
        const Size(768 * 2, 1024 * 2),
      ];

      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deliveryInitialRouteProvider
                  .overrideWithValue(RoutePaths.dashboard),
              deliveryStorageServiceProvider
                  .overrideWithValue(_StubDeliveryStorageService()),
              deliveryDashboardRepositoryProvider
                  .overrideWithValue(_FakeDeliveryDashboardRepository()),
              deliveryOrdersRepositoryProvider
                  .overrideWithValue(_FakeDeliveryOrdersRepository()),
              deliveryEarningsRepositoryProvider
                  .overrideWithValue(_FakeDeliveryEarningsRepository()),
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

        for (final tab in ['Orders', 'Earnings', 'Profile', 'Home']) {
          await tester.tap(find.text(tab));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }

      tester.view.resetPhysicalSize();
    });

    testWidgets(
        'Dynamic connectivity changes and dialog logout transitions preserve shell dependents cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final connectivityNotifier = _FixedConnectivityNotifier(true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deliveryInitialRouteProvider
                .overrideWithValue(RoutePaths.dashboard),
            deliveryStorageServiceProvider
                .overrideWithValue(_StubDeliveryStorageService()),
            deliveryAuthRepositoryProvider.overrideWithValue(
              _FakeDeliveryAuthRepository(
                initialProfile: const RiderProfile(
                  id: 'rider_1',
                  name: 'Saif Rider',
                  phone: '9876543210',
                  cityZone: 'Ranchi',
                  vehicleType: RiderVehicleType.bike,
                  vehicleNumber: 'JH 01 AB 4821',
                  kycStatus: RiderKycStatus.verified,
                ),
              ),
            ),
            deliveryDashboardRepositoryProvider
                .overrideWithValue(_FakeDeliveryDashboardRepository()),
            deliveryOrdersRepositoryProvider
                .overrideWithValue(_FakeDeliveryOrdersRepository()),
            deliveryEarningsRepositoryProvider
                .overrideWithValue(_FakeDeliveryEarningsRepository()),
            isDeviceOnlineProvider.overrideWith((_) => connectivityNotifier),
            locationTrackingServiceProvider
                .overrideWithValue(const _StubLocationTrackingService()),
            socketTrackingServiceProvider
                .overrideWithValue(_StubSocketTrackingService()),
          ],
          child: const DeliveryApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Dynamically toggle connectivity false -> true while shell & tabs are active
      connectivityNotifier.state = false;
      await tester.pumpAndSettle();
      expect(
        find.text('No Internet Connection — Waiting to reconnect'),
        findsOneWidget,
      );

      connectivityNotifier.state = true;
      await tester.pumpAndSettle();
      expect(
        find.text('No Internet Connection — Waiting to reconnect'),
        findsNothing,
      );

      // Navigate to Profile, open Log Out dialog and confirm logout cleanly
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout'));
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Log Out'));
      await tester.pumpAndSettle();

      expect(find.text('Login to Continue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('DeliveryStorageService preserves tokens even if secure storage throws',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final storage = DeliveryStorageService(
        secureStorage: _FailingSecureStorage(),
        prefs: prefs,
      );

      await storage.saveTokens(
        accessToken: 'jwt_access_test',
        refreshToken: 'jwt_refresh_test',
      );
      expect(await storage.hasSession(), isTrue);
      expect(await storage.getAccessToken(), 'jwt_access_test');
      expect(await storage.getRefreshToken(), 'jwt_refresh_test');

      await storage.clearSession();
      expect(await storage.hasSession(), isFalse);
      expect(await storage.getAccessToken(), isNull);
    });
  });
}

class _FailingSecureStorage extends FlutterSecureStorage {
  const _FailingSecureStorage();

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(code: 'KEYSTORE_WRITE_ERR');
  }

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(code: 'BAD_DECRYPT');
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(code: 'KEYSTORE_DEL_ERR');
  }
}
