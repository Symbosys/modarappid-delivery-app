import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final locationTrackingServiceProvider =
    Provider<LocationTrackingService>((ref) {
  return const LocationTrackingService();
});

final socketTrackingServiceProvider = Provider<SocketTrackingService>((ref) {
  final service = SocketTrackingService();
  ref.onDispose(service.dispose);
  return service;
});
