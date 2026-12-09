import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/services/delivery_storage_service.dart';
import 'models/delivery_order_models.dart';

/// Repository for Rider Duty Dashboard, Online/Offline sync, and Order Accept/Reject.
/// Connects cleanly to `/v1/delivery/...` endpoints with structured sample fallback
/// when backend delivery routes are not yet mounted.
class DeliveryDashboardRepository {
  DeliveryDashboardRepository({
    required DeliveryDioClient dioClient,
    required DeliveryStorageService storageService,
  })  : _dio = dioClient,
        _storage = storageService;

  final DeliveryDioClient _dio;
  final DeliveryStorageService _storage;

  Future<RiderDashboardSummary> fetchDashboard() async {
    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.dashboard);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final availableList = payload['availableOrders'] is List
            ? (payload['availableOrders'] as List)
                .whereType<Map<String, dynamic>>()
                .map(DeliveryOrderTask.fromJson)
                .toList()
            : const <DeliveryOrderTask>[];
        final active = payload['activeOrder'] is Map<String, dynamic>
            ? DeliveryOrderTask.fromJson(
                payload['activeOrder'] as Map<String, dynamic>,
              )
            : null;
        final incoming = payload['incomingRequest'] is Map<String, dynamic>
            ? DeliveryOrderTask.fromJson(
                payload['incomingRequest'] as Map<String, dynamic>,
              )
            : null;

        return RiderDashboardSummary(
          todayEarnings: (payload['todayEarnings'] as num?)?.toDouble() ?? 0,
          tripsCompleted: (payload['tripsCompleted'] as num?)?.toInt() ?? 0,
          onlineHours: (payload['onlineHours'] as num?)?.toDouble() ?? 0,
          acceptanceRate: (payload['acceptanceRate'] as num?)?.toInt() ?? 96,
          isOnline: payload['isOnline'] as bool?,
          isAvailable: payload['isAvailable'] as bool? ?? true,
          availableOrders: availableList,
          activeOrder: active,
          incomingRequest: incoming,
        );
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    return RiderDashboardSummary(
      todayEarnings: 640,
      tripsCompleted: 8,
      onlineHours: 4.5,
      acceptanceRate: 96,
      availableOrders: sampleAvailableOrders(),
      incomingRequest: sampleIncomingRequest(),
    );
  }

  Future<bool> setDutyStatus(bool isOnline) async {
    try {
      await _dio.patch<dynamic>(
        DeliveryApiConstants.dutyToggle,
        data: <String, dynamic>{'isOnline': isOnline},
      );
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    await _storage.saveRiderMeta(isOnline: isOnline);
    return isOnline;
  }

  Future<void> sendRiderLocation({
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _dio.post<dynamic>(
        DeliveryApiConstants.locationUpdate,
        data: <String, dynamic>{
          'latitude': latitude,
          'longitude': longitude,
        },
      );
    } catch (_) {
      // Non-fatal during UI preview
    }
  }

  Future<DeliveryOrderTask> acceptOrder(DeliveryOrderTask order) async {
    try {
      final response = await _dio.post<dynamic>(
        DeliveryApiConstants.acceptOrder(order.orderId),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload.containsKey('orderId') || payload.containsKey('id')) {
          return DeliveryOrderTask.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    return order.copyWith(stage: DeliveryOrderStage.partnerAssigned);
  }

  Future<void> rejectOrder(String orderId) async {
    try {
      await _dio.post<dynamic>(
        DeliveryApiConstants.rejectOrder(orderId),
      );
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
  }

  static DeliveryOrderTask sampleIncomingRequest() {
    return DeliveryOrderTask(
      orderId: 'MODAR-90421',
      orderNumber: 'MODAR-90421',
      stage: DeliveryOrderStage.readyForPickup,
      storeId: 'store_stylehub_1',
      storeName: 'StyleHub Boutique',
      storeAddress: 'Main Road, Opposite Firayalal, Ranchi',
      storePhone: '+91 9835111222',
      storeLatitude: 23.3662,
      storeLongitude: 85.3256,
      customerName: 'Ananya Sharma',
      customerPhone: '+91 9812345321',
      dropAddress: 'Flat 204, Green Residency',
      dropArea: 'Harmu Housing Colony',
      dropCity: 'Ranchi',
      dropPincode: '834002',
      dropLatitude: 23.3568,
      dropLongitude: 85.3012,
      pickupDistanceKm: 1.1,
      dropDistanceKm: 2.6,
      estimatedMinutes: 20,
      orderTotal: 1199,
      riderEarning: 65,
      surgeBonus: 15,
      paymentMethod: DeliveryPaymentMethod.cod,
      items: const [
        DeliveryOrderItemSummary(
          productName: 'Essential Hoodie – Beige',
          brand: 'StyleHub',
          size: 'M',
          color: 'Beige',
          quantity: 1,
          unitPrice: 1199,
        ),
      ],
      deliveryOtp: '4829',
      placedAt: DateTime(2026, 12, 7, 11, 55),
    );
  }

  static List<DeliveryOrderTask> sampleAvailableOrders() {
    return [
      DeliveryOrderTask(
        orderId: 'MODAR-90425',
        orderNumber: 'MODAR-90425',
        stage: DeliveryOrderStage.readyForPickup,
        storeId: 'store_urban_2',
        storeName: 'Urban Wear Studio',
        storeAddress: 'Kanke Road, Near Reliance Mall, Ranchi',
        storePhone: '+91 9835444555',
        storeLatitude: 23.3941,
        storeLongitude: 85.3182,
        customerName: 'Rahul Verma',
        customerPhone: '+91 9876543219',
        dropAddress: 'House 18, Ashok Nagar',
        dropArea: 'Ashok Nagar',
        dropCity: 'Ranchi',
        dropPincode: '834002',
        dropLatitude: 23.3471,
        dropLongitude: 85.3054,
        pickupDistanceKm: 1.4,
        dropDistanceKm: 3.1,
        estimatedMinutes: 24,
        orderTotal: 2499,
        riderEarning: 75,
        surgeBonus: 10,
        paymentMethod: DeliveryPaymentMethod.prepaid,
        items: const [
          DeliveryOrderItemSummary(
            productName: 'Classic Sneakers – Black/White',
            brand: 'Urban Wear',
            size: 'UK 9',
            color: 'Black/White',
            quantity: 1,
            unitPrice: 2499,
          ),
        ],
        deliveryOtp: '7193',
        placedAt: DateTime(2026, 12, 7, 11, 58),
      ),
      DeliveryOrderTask(
        orderId: 'MODAR-90428',
        orderNumber: 'MODAR-90428',
        stage: DeliveryOrderStage.readyForPickup,
        storeId: 'store_trend_3',
        storeName: 'TrendWear Boutique',
        storeAddress: 'Doranda Main Road, Ranchi',
        storePhone: '+91 9835777888',
        storeLatitude: 23.3324,
        storeLongitude: 85.3210,
        customerName: 'Priya Singh',
        customerPhone: '+91 9801122334',
        dropAddress: 'B-12, Hinoo Enclave',
        dropArea: 'Hinoo',
        dropCity: 'Ranchi',
        dropPincode: '834002',
        dropLatitude: 23.3245,
        dropLongitude: 85.3145,
        pickupDistanceKm: 0.9,
        dropDistanceKm: 1.8,
        estimatedMinutes: 16,
        orderTotal: 1599,
        riderEarning: 55,
        surgeBonus: 0,
        paymentMethod: DeliveryPaymentMethod.cod,
        items: const [
          DeliveryOrderItemSummary(
            productName: "Women's Cable Knit Sweater",
            brand: 'TrendWear',
            size: 'S',
            color: 'Cream',
            quantity: 1,
            unitPrice: 1599,
          ),
        ],
        deliveryOtp: '3054',
        placedAt: DateTime(2026, 12, 7, 12, 01),
      ),
    ];
  }
}
