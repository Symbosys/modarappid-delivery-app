import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/delivery_api_constants.dart';
import '../network/delivery_dio_client.dart';
import '../services/delivery_storage_service.dart';
import '../services/location_tracking_service.dart';
import '../services/socket_tracking_service.dart';

final deliveryStorageServiceProvider = Provider<DeliveryStorageService>((ref) {
  return DeliveryStorageService();
});

final deliveryDioClientProvider = Provider<DeliveryDioClient>((ref) {
  final storage = ref.watch(deliveryStorageServiceProvider);
  return DeliveryDioClient(storageService: storage);
});

final deliveryBackendHealthProvider = FutureProvider<bool>((ref) async {
  final client = ref.watch(deliveryDioClientProvider);
  try {
    final res = await client.get<dynamic>(DeliveryApiConstants.health);
    return res.statusCode == 200;
  } catch (_) {
    return false;
  }
});

final locationTrackingServiceProvider =
    Provider<LocationTrackingService>((ref) {
  return const LocationTrackingService();
});

final socketTrackingServiceProvider = Provider<SocketTrackingService>((ref) {
  final service = SocketTrackingService();
  ref.onDispose(service.dispose);
  return service;
});
