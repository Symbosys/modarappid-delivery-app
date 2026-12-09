import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/delivery_core_providers.dart';
import '../../data/delivery_notifications_repository.dart';

export '../../data/delivery_notifications_repository.dart'
    show RiderNotificationItem;

final deliveryNotificationsRepositoryProvider =
    Provider<DeliveryNotificationsRepository>((ref) {
  return DeliveryNotificationsRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
  );
});

final deliveryNotificationsProvider = StateNotifierProvider<
    DeliveryNotificationsNotifier, List<RiderNotificationItem>>((ref) {
  return DeliveryNotificationsNotifier(
    ref.watch(deliveryNotificationsRepositoryProvider),
  );
});

class DeliveryNotificationsNotifier
    extends StateNotifier<List<RiderNotificationItem>> {
  DeliveryNotificationsNotifier(this._repo)
      : super(DeliveryNotificationsRepository.sampleNotifications);

  final DeliveryNotificationsRepository _repo;
  bool _hasLoaded = false;

  Future<void> loadNotifications({bool force = false}) async {
    if (_hasLoaded && !force) return;
    try {
      final items = await _repo.fetchNotifications();
      if (!mounted) return;
      _hasLoaded = true;
      state = items;
    } catch (_) {
      // Keep current/default notifications on unexpected errors.
    }
  }

  Future<void> markRead(String id) async {
    state = [
      for (final n in state) n.id == id ? n.copyWith(isRead: true) : n,
    ];
    try {
      await _repo.markRead(id);
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    state = [for (final n in state) n.copyWith(isRead: true)];
    try {
      await _repo.markAllRead();
    } catch (_) {}
  }
}
