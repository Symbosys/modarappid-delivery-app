import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';
import '../../dashboard/data/models/delivery_order_models.dart';

/// Repository for Rider trip history and Active Delivery status transitions.
class DeliveryOrdersRepository {
  DeliveryOrdersRepository({required DeliveryDioClient dioClient})
      : _dio = dioClient;

  final DeliveryDioClient _dio;

  Future<List<DeliveryOrderTask>> fetchOrders() async {
    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.orders);
      final data = response.data;
      final List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        list = const [];
      }
      if (list.isNotEmpty) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(DeliveryOrderTask.fromJson)
            .toList();
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    return sampleHistoryOrders();
  }

  Future<DeliveryOrderTask?> fetchOrderDetails(String orderId) async {
    try {
      final response =
          await _dio.get<dynamic>(DeliveryApiConstants.orderDetails(orderId));
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload['orderId'] != null || payload['id'] != null) {
          return DeliveryOrderTask.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    return null;
  }

  Future<DeliveryOrderTask> updateOrderStatus({
    required DeliveryOrderTask order,
    required DeliveryOrderStage nextStage,
    String? otp,
    String? proofPhotoPath,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        DeliveryApiConstants.orderStatus(order.orderId),
        data: <String, dynamic>{
          'status': nextStage.apiValue,
          if (otp != null && otp.isNotEmpty)
            (nextStage == DeliveryOrderStage.pickedUp
                ? 'pickupOtp'
                : 'deliveryOtp'): otp,
          if (proofPhotoPath != null && proofPhotoPath.isNotEmpty)
            'proofPhotoPath': proofPhotoPath,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        if (payload['orderId'] != null || payload['id'] != null) {
          return DeliveryOrderTask.fromJson(payload);
        }
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
    return order.copyWith(stage: nextStage);
  }

  static List<DeliveryOrderTask> sampleHistoryOrders() {
    return [
      DeliveryOrderTask(
        orderId: 'MODAR-90431',
        orderNumber: 'MODAR-90431',
        stage: DeliveryOrderStage.readyForPickup,
        storeId: 'store_stylehub_2',
        storeName: 'StyleHub Boutique',
        storeAddress: 'MG Road, Hazratganj, Ranchi',
        storePhone: '+91 9835111222',
        storeLatitude: 23.3662,
        storeLongitude: 85.3256,
        customerName: 'Aarav Verma',
        customerPhone: '+91 9822334455',
        dropAddress: '402, Emerald Plaza',
        dropArea: 'Kanke Road',
        dropCity: 'Ranchi',
        dropPincode: '834008',
        dropLatitude: 23.3941,
        dropLongitude: 85.3182,
        pickupDistanceKm: 1.6,
        dropDistanceKm: 2.5,
        estimatedMinutes: 26,
        orderTotal: 1649,
        riderEarning: 65,
        surgeBonus: 10,
        paymentMethod: DeliveryPaymentMethod.prepaid,
        items: const [
          DeliveryOrderItemSummary(
            productName: 'Linen Summer Shirt',
            brand: 'StyleHub',
            size: 'M',
            color: 'Sky Blue',
            quantity: 2,
            unitPrice: 824.5,
          ),
        ],
        placedAt: DateTime(2026, 12, 7, 12, 20),
      ),
      DeliveryOrderTask(
        orderId: 'MODAR-90388',
        orderNumber: 'MODAR-90388',
        stage: DeliveryOrderStage.delivered,
        storeId: 'store_stylehub_1',
        storeName: 'StyleHub Boutique',
        storeAddress: 'Main Road, Opposite Firayalal, Ranchi',
        storePhone: '+91 9835111222',
        storeLatitude: 23.3662,
        storeLongitude: 85.3256,
        customerName: 'Rohan Mehta',
        customerPhone: '+91 9811223344',
        dropAddress: '301, Sapphire Towers',
        dropArea: 'Lalpur',
        dropCity: 'Ranchi',
        dropPincode: '834001',
        dropLatitude: 23.3722,
        dropLongitude: 85.3371,
        pickupDistanceKm: 0.8,
        dropDistanceKm: 2.1,
        estimatedMinutes: 19,
        orderTotal: 1899,
        riderEarning: 60,
        surgeBonus: 10,
        paymentMethod: DeliveryPaymentMethod.prepaid,
        items: const [
          DeliveryOrderItemSummary(
            productName: 'Slim Fit Denim Jacket',
            brand: 'StyleHub',
            size: 'L',
            color: 'Indigo',
            quantity: 1,
            unitPrice: 1899,
          ),
        ],
        placedAt: DateTime(2026, 12, 7, 10, 15),
      ),
      DeliveryOrderTask(
        orderId: 'MODAR-90372',
        orderNumber: 'MODAR-90372',
        stage: DeliveryOrderStage.delivered,
        storeId: 'store_urban_2',
        storeName: 'Urban Wear Studio',
        storeAddress: 'Kanke Road, Near Reliance Mall, Ranchi',
        storePhone: '+91 9835444555',
        storeLatitude: 23.3941,
        storeLongitude: 85.3182,
        customerName: 'Neha Kumari',
        customerPhone: '+91 9900112233',
        dropAddress: 'Plot 44, Bariatu Road',
        dropArea: 'Bariatu',
        dropCity: 'Ranchi',
        dropPincode: '834009',
        dropLatitude: 23.3982,
        dropLongitude: 85.3490,
        pickupDistanceKm: 1.3,
        dropDistanceKm: 2.8,
        estimatedMinutes: 23,
        orderTotal: 1299,
        riderEarning: 70,
        surgeBonus: 0,
        paymentMethod: DeliveryPaymentMethod.cod,
        items: const [
          DeliveryOrderItemSummary(
            productName: 'Cotton Kurti Set',
            brand: 'Urban Wear',
            size: 'M',
            color: 'Lavender',
            quantity: 1,
            unitPrice: 1299,
          ),
        ],
        placedAt: DateTime(2026, 12, 7, 9, 20),
      ),
      DeliveryOrderTask(
        orderId: 'MODAR-90351',
        orderNumber: 'MODAR-90351',
        stage: DeliveryOrderStage.cancelled,
        storeId: 'store_trend_3',
        storeName: 'TrendWear Boutique',
        storeAddress: 'Doranda Main Road, Ranchi',
        storePhone: '+91 9835777888',
        storeLatitude: 23.3324,
        storeLongitude: 85.3210,
        customerName: 'Amit Raj',
        customerPhone: '+91 9700112299',
        dropAddress: '12, Argora Chowk',
        dropArea: 'Argora',
        dropCity: 'Ranchi',
        dropPincode: '834002',
        dropLatitude: 23.3522,
        dropLongitude: 85.3022,
        pickupDistanceKm: 1.0,
        dropDistanceKm: 1.9,
        estimatedMinutes: 18,
        orderTotal: 999,
        riderEarning: 50,
        surgeBonus: 0,
        paymentMethod: DeliveryPaymentMethod.prepaid,
        items: const [
          DeliveryOrderItemSummary(
            productName: 'Polo Cotton Tee',
            brand: 'TrendWear',
            size: 'XL',
            color: 'Black',
            quantity: 1,
            unitPrice: 999,
          ),
        ],
        placedAt: DateTime(2026, 12, 6, 18, 45),
      ),
    ];
  }
}
