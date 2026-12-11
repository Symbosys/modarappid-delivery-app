import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../../../core/services/delivery_push_alert_service.dart';
import '../../../../core/services/delivery_storage_service.dart';
import '../../../../core/services/location_tracking_service.dart';
import '../../../../core/services/socket_tracking_service.dart';
import '../../data/delivery_dashboard_repository.dart';
import '../../data/models/delivery_order_models.dart';

final deliveryDashboardRepositoryProvider =
    Provider<DeliveryDashboardRepository>((ref) {
  return DeliveryDashboardRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
    storageService: ref.watch(deliveryStorageServiceProvider),
  );
});

class DeliveryDashboardState {
  const DeliveryDashboardState({
    this.isLoading = false,
    this.isSyncingDuty = false,
    this.isOnline = false,
    this.gpsStatusLabel = 'GPS Standby',
    this.todayEarnings = 0,
    this.tripsCompleted = 0,
    this.onlineHours = 0,
    this.acceptanceRate = 96,
    this.availableOrders = const [],
    this.activeOrder,
    this.incomingRequest,
    this.requestSecondsRemaining = 0,
    this.errorMessage,
  });

  final bool isLoading;
  final bool isSyncingDuty;
  final bool isOnline;
  final String gpsStatusLabel;
  final double todayEarnings;
  final int tripsCompleted;
  final double onlineHours;
  final int acceptanceRate;
  final List<DeliveryOrderTask> availableOrders;
  final DeliveryOrderTask? activeOrder;
  final DeliveryOrderTask? incomingRequest;
  final int requestSecondsRemaining;
  final String? errorMessage;

  DeliveryDashboardState copyWith({
    bool? isLoading,
    bool? isSyncingDuty,
    bool? isOnline,
    String? gpsStatusLabel,
    double? todayEarnings,
    int? tripsCompleted,
    double? onlineHours,
    int? acceptanceRate,
    List<DeliveryOrderTask>? availableOrders,
    DeliveryOrderTask? activeOrder,
    bool clearActiveOrder = false,
    DeliveryOrderTask? incomingRequest,
    bool clearIncomingRequest = false,
    int? requestSecondsRemaining,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryDashboardState(
      isLoading: isLoading ?? this.isLoading,
      isSyncingDuty: isSyncingDuty ?? this.isSyncingDuty,
      isOnline: isOnline ?? this.isOnline,
      gpsStatusLabel: gpsStatusLabel ?? this.gpsStatusLabel,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      tripsCompleted: tripsCompleted ?? this.tripsCompleted,
      onlineHours: onlineHours ?? this.onlineHours,
      acceptanceRate: acceptanceRate ?? this.acceptanceRate,
      availableOrders: availableOrders ?? this.availableOrders,
      activeOrder:
          clearActiveOrder ? null : (activeOrder ?? this.activeOrder),
      incomingRequest: clearIncomingRequest
          ? null
          : (incomingRequest ?? this.incomingRequest),
      requestSecondsRemaining:
          requestSecondsRemaining ?? this.requestSecondsRemaining,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final deliveryDashboardProvider =
    StateNotifierProvider<DeliveryDashboardNotifier, DeliveryDashboardState>(
        (ref) {
  return DeliveryDashboardNotifier(
    ref.watch(deliveryDashboardRepositoryProvider),
    ref.watch(deliveryStorageServiceProvider),
    ref.watch(locationTrackingServiceProvider),
    ref.watch(socketTrackingServiceProvider),
    ref.watch(deliveryDioClientProvider),
  );
});

class DeliveryDashboardNotifier extends StateNotifier<DeliveryDashboardState> {
  DeliveryDashboardNotifier(
    this._repo,
    this._storage,
    this._locationService,
    this._socketService,
    this._dioClient,
  ) : super(const DeliveryDashboardState()) {
    _listenSocketEvents();
  }

  final DeliveryDashboardRepository _repo;
  final DeliveryStorageService _storage;
  final LocationTrackingService _locationService;
  final SocketTrackingService _socketService;
  final DeliveryDioClient _dioClient;

  Timer? _countdownTimer;
  StreamSubscription<Map<String, dynamic>>? _newRequestSub;
  StreamSubscription<Map<String, dynamic>>? _orderUpdateSub;
  StreamSubscription<Map<String, dynamic>>? _fcmOfferSub;

  void _listenSocketEvents() {
    _newRequestSub = _socketService.newRequestStream.listen((payload) {
      if (!mounted) return;
      final incoming = DeliveryOrderTask.fromJson(payload);
      if (incoming.orderId.isEmpty) return;

      final alreadyQueued =
          state.availableOrders.any((o) => o.orderId == incoming.orderId);
      final updatedQueue = alreadyQueued
          ? state.availableOrders
          : [incoming, ...state.availableOrders];
      state = state.copyWith(availableOrders: updatedQueue);

      if (state.isOnline && state.activeOrder == null) {
        triggerIncomingRequest(incoming);
      }
    });

    _orderUpdateSub = _socketService.orderUpdateStream.listen((payload) {
      if (!mounted) return;
      final active = state.activeOrder;
      final orderId = payload['orderId']?.toString();
      final status = payload['status']?.toString();
      if (active != null &&
          orderId != null &&
          orderId == active.orderId &&
          status != null &&
          status.isNotEmpty) {
        updateActiveOrderStage(DeliveryOrderStage.fromString(status));
      }
    });

    _fcmOfferSub =
        DeliveryPushAlertService.instance.incomingOfferStream.listen((_) {
      if (mounted) {
        unawaited(loadDashboard());
      }
    });
  }

  Future<void> _connectSocketAndJoinRooms({String? activeOrderId}) async {
    try {
      final token = await _storage.getAccessToken();
      final riderId = await _storage.getRiderId();
      _socketService.connect(authToken: token);
      if (riderId != null && riderId.isNotEmpty) {
        _socketService.joinPartnerRoom(riderId);
      }
      if (activeOrderId != null && activeOrderId.isNotEmpty) {
        _socketService.joinOrderRoom(activeOrderId);
      }
    } catch (_) {}
  }

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      bool savedOnline = false;
      try {
        savedOnline = await _storage.getIsOnline();
      } catch (_) {}

      final summary = await _repo.fetchDashboard();
      if (!mounted) return;

      final nextOnline = summary.isOnline ?? savedOnline;
      if (summary.isOnline != null && summary.isOnline != savedOnline) {
        try {
          await _storage.saveRiderMeta(isOnline: nextOnline);
        } catch (_) {}
      }

      final nextActive = state.activeOrder ?? summary.activeOrder;
      final nextIncoming = (nextOnline && nextActive == null)
          ? (state.incomingRequest ?? summary.incomingRequest)
          : null;

      state = state.copyWith(
        isLoading: false,
        isOnline: nextOnline,
        gpsStatusLabel: nextOnline ? 'GPS Active • Live' : 'GPS Standby',
        todayEarnings: summary.todayEarnings,
        tripsCompleted: summary.tripsCompleted,
        onlineHours: summary.onlineHours,
        acceptanceRate: summary.acceptanceRate,
        availableOrders: summary.availableOrders,
        activeOrder: nextActive,
        incomingRequest: nextIncoming,
        clearIncomingRequest: nextIncoming == null,
        requestSecondsRemaining: nextIncoming != null ? 30 : 0,
      );

      if (nextIncoming != null) {
        _startRequestCountdown();
        unawaited(DeliveryPushAlertService.instance.startRinging());
      }
      unawaited(DeliveryPushAlertService.instance.syncTokenWithBackend(_dioClient));
      if (nextOnline) {
        unawaited(_connectSocketAndJoinRooms(activeOrderId: nextActive?.orderId));
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> toggleDutyStatus(bool goOnline) async {
    state = state.copyWith(isSyncingDuty: true, clearError: true);
    try {
      await _repo.setDutyStatus(goOnline);
    } on DeliveryApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isSyncingDuty: false,
        errorMessage: e.message,
      );
      return;
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isSyncingDuty: false,
        errorMessage: e.toString(),
      );
      return;
    }

    if (!mounted) return;

    if (goOnline) {
      String gpsLabel = 'GPS Active • Live';
      try {
        final pos = await _locationService.getCurrentPosition();
        if (pos != null) {
          await _repo.sendRiderLocation(
            latitude: pos.latitude,
            longitude: pos.longitude,
          );
          gpsLabel = 'GPS Active • Accurate';
        }
      } catch (_) {
        gpsLabel = 'GPS Ready • Zone Mode';
      }

      await _connectSocketAndJoinRooms(activeOrderId: state.activeOrder?.orderId);

      if (!mounted) return;

      final candidateRequest = state.activeOrder == null
          ? (state.incomingRequest ??
              (state.availableOrders.isNotEmpty
                  ? DeliveryDashboardRepository.sampleIncomingRequest()
                  : null))
          : null;

      state = state.copyWith(
        isSyncingDuty: false,
        isOnline: true,
        gpsStatusLabel: gpsLabel,
        incomingRequest: candidateRequest,
        clearIncomingRequest: candidateRequest == null,
        requestSecondsRemaining: candidateRequest != null ? 30 : 0,
      );

      if (candidateRequest != null) {
        _startRequestCountdown();
      }
    } else {
      _countdownTimer?.cancel();
      unawaited(DeliveryPushAlertService.instance.stopRinging());
      try {
        _socketService.disconnect();
      } catch (_) {}

      state = state.copyWith(
        isSyncingDuty: false,
        isOnline: false,
        gpsStatusLabel: 'GPS Standby',
        clearIncomingRequest: true,
        requestSecondsRemaining: 0,
      );
    }
  }

  void triggerIncomingRequest([DeliveryOrderTask? customRequest]) {
    if (!state.isOnline || state.activeOrder != null) return;
    final req =
        customRequest ?? DeliveryDashboardRepository.sampleIncomingRequest();
    state = state.copyWith(
      incomingRequest: req,
      requestSecondsRemaining: 30,
    );
    unawaited(DeliveryPushAlertService.instance.startRinging());
    _startRequestCountdown();
  }

  void _startRequestCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (state.incomingRequest == null) {
        timer.cancel();
        unawaited(DeliveryPushAlertService.instance.stopRinging());
        return;
      }
      if (state.requestSecondsRemaining <= 1) {
        timer.cancel();
        unawaited(DeliveryPushAlertService.instance.stopRinging());
        state = state.copyWith(
          clearIncomingRequest: true,
          requestSecondsRemaining: 0,
        );
      } else {
        state = state.copyWith(
          requestSecondsRemaining: state.requestSecondsRemaining - 1,
        );
      }
    });
  }

  Future<DeliveryOrderTask?> acceptOrder(DeliveryOrderTask order) async {
    _countdownTimer?.cancel();
    unawaited(DeliveryPushAlertService.instance.stopRinging());
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final accepted = await _repo.acceptOrder(order);
      if (!mounted) return null;

      try {
        _socketService.joinOrderRoom(accepted.orderId);
      } catch (_) {}

      final remainingQueue = state.availableOrders
          .where((o) => o.orderId != order.orderId)
          .toList();

      state = state.copyWith(
        isLoading: false,
        activeOrder: accepted,
        availableOrders: remainingQueue,
        clearIncomingRequest: true,
        requestSecondsRemaining: 0,
      );
      return accepted;
    } catch (e) {
      if (!mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return null;
    }
  }

  Future<void> rejectIncomingRequest(String orderId) async {
    _countdownTimer?.cancel();
    unawaited(DeliveryPushAlertService.instance.stopRinging());
    try {
      await _repo.rejectOrder(orderId);
    } catch (_) {}
    if (!mounted) return;

    final nextRate = (state.acceptanceRate - 1).clamp(70, 100);
    state = state.copyWith(
      clearIncomingRequest: true,
      requestSecondsRemaining: 0,
      acceptanceRate: nextRate,
    );
  }

  void updateActiveOrderStage(DeliveryOrderStage stage) {
    final active = state.activeOrder;
    if (active == null) return;
    if (stage == DeliveryOrderStage.delivered ||
        stage == DeliveryOrderStage.cancelled) {
      completeActiveOrder(delivered: stage == DeliveryOrderStage.delivered);
      return;
    }
    state = state.copyWith(activeOrder: active.copyWith(stage: stage));
  }

  void completeActiveOrder({bool delivered = true}) {
    final active = state.activeOrder;
    if (active == null) return;
    state = state.copyWith(
      clearActiveOrder: true,
      todayEarnings:
          delivered ? state.todayEarnings + active.totalTripPayout : state.todayEarnings,
      tripsCompleted:
          delivered ? state.tripsCompleted + 1 : state.tripsCompleted,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _newRequestSub?.cancel();
    _orderUpdateSub?.cancel();
    _fcmOfferSub?.cancel();
    unawaited(DeliveryPushAlertService.instance.stopRinging());
    super.dispose();
  }
}
