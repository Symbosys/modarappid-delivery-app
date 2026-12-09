import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../../dashboard/data/models/delivery_order_models.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../../data/delivery_orders_repository.dart';

final deliveryOrdersRepositoryProvider = Provider<DeliveryOrdersRepository>((ref) {
  return DeliveryOrdersRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
  );
});

class DeliveryOrdersState {
  const DeliveryOrdersState({
    this.isLoading = false,
    this.isUpdatingStatus = false,
    this.historyOrders = const [],
    this.errorMessage,
  });

  final bool isLoading;
  final bool isUpdatingStatus;
  final List<DeliveryOrderTask> historyOrders;
  final String? errorMessage;

  List<DeliveryOrderTask> get upcomingOrders => historyOrders
      .where((o) => o.stage == DeliveryOrderStage.readyForPickup)
      .toList();

  List<DeliveryOrderTask> get completedOrders => historyOrders
      .where((o) => o.stage == DeliveryOrderStage.delivered)
      .toList();

  List<DeliveryOrderTask> get cancelledOrders => historyOrders
      .where((o) => o.stage == DeliveryOrderStage.cancelled)
      .toList();

  DeliveryOrdersState copyWith({
    bool? isLoading,
    bool? isUpdatingStatus,
    List<DeliveryOrderTask>? historyOrders,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryOrdersState(
      isLoading: isLoading ?? this.isLoading,
      isUpdatingStatus: isUpdatingStatus ?? this.isUpdatingStatus,
      historyOrders: historyOrders ?? this.historyOrders,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final deliveryOrdersProvider =
    StateNotifierProvider<DeliveryOrdersNotifier, DeliveryOrdersState>((ref) {
  return DeliveryOrdersNotifier(
    ref.watch(deliveryOrdersRepositoryProvider),
    ref,
  );
});

class DeliveryOrdersNotifier extends StateNotifier<DeliveryOrdersState> {
  DeliveryOrdersNotifier(this._repo, this._ref)
      : super(const DeliveryOrdersState());

  final DeliveryOrdersRepository _repo;
  final Ref _ref;

  Future<void> loadOrders() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final fetched = await _repo.fetchOrders();
      if (!mounted) return;
      final existingIds = state.historyOrders.map((o) => o.orderId).toSet();
      final merged = <DeliveryOrderTask>[
        ...state.historyOrders,
        ...fetched.where((o) => !existingIds.contains(o.orderId)),
      ];
      state = state.copyWith(isLoading: false, historyOrders: merged);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
    }
  }

  Future<DeliveryOrderTask?> advanceOrderStage({
    required DeliveryOrderTask order,
    required DeliveryOrderStage nextStage,
    String? otp,
    String? proofPhotoPath,
  }) async {
    state = state.copyWith(isUpdatingStatus: true, clearError: true);
    try {
      final updated = await _repo.updateOrderStatus(
        order: order,
        nextStage: nextStage,
        otp: otp,
        proofPhotoPath: proofPhotoPath,
      );
      if (!mounted) return null;

      _ref.read(deliveryDashboardProvider.notifier).updateActiveOrderStage(nextStage);

      if (nextStage == DeliveryOrderStage.delivered ||
          nextStage == DeliveryOrderStage.cancelled) {
        final deduped = state.historyOrders
            .where((o) => o.orderId != updated.orderId)
            .toList();
        state = state.copyWith(
          isUpdatingStatus: false,
          historyOrders: [updated, ...deduped],
        );
      } else {
        state = state.copyWith(isUpdatingStatus: false);
      }
      return updated;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isUpdatingStatus: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  DeliveryOrderTask? findById(String orderId) {
    final dashState = _ref.read(deliveryDashboardProvider);
    final active = dashState.activeOrder;
    if (active != null && active.orderId == orderId) return active;
    for (final order in dashState.availableOrders) {
      if (order.orderId == orderId) return order;
    }
    for (final order in state.historyOrders) {
      if (order.orderId == orderId) return order;
    }
    return null;
  }
}
