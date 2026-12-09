import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../constants/delivery_api_constants.dart';

/// Socket.IO real-time bridge matching `moda-backend` `TrackingGateway`.
class SocketTrackingService {
  io.Socket? _socket;
  bool _isConnected = false;
  String? _partnerId;

  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();
  final StreamController<Map<String, dynamic>> _orderUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _newRequestController =
      StreamController<Map<String, dynamic>>.broadcast();

  bool get isConnected => _isConnected;
  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<Map<String, dynamic>> get orderUpdateStream =>
      _orderUpdateController.stream;
  Stream<Map<String, dynamic>> get newRequestStream =>
      _newRequestController.stream;

  void connect({String? authToken}) {
    if (_socket != null && _isConnected) return;

    final optionsBuilder = io.OptionBuilder()
        .setTransports(<String>['websocket', 'polling'])
        .disableAutoConnect();

    if (authToken != null && authToken.isNotEmpty) {
      optionsBuilder.setExtraHeaders(<String, String>{
        'Authorization': 'Bearer $authToken',
      });
    }

    _socket = io.io(
      DeliveryApiConstants.socketBaseUrl,
      optionsBuilder.build(),
    );

    _socket?.onConnect((_) {
      _isConnected = true;
      _connectionController.add(true);
      final pid = _partnerId;
      if (pid != null && pid.isNotEmpty) {
        _socket?.emit('join_partner_room', <String, dynamic>{'partnerId': pid});
      }
    });

    _socket?.onDisconnect((_) {
      _isConnected = false;
      _connectionController.add(false);
    });

    _socket?.on('order:status_update', (data) {
      if (data is Map) {
        _orderUpdateController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket?.on('delivery:new_request', (data) {
      if (data is Map) {
        _newRequestController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket?.connect();
  }

  void joinPartnerRoom(String partnerId) {
    final normalized = partnerId.trim();
    if (normalized.isEmpty) return;
    _partnerId = normalized;
    if (_socket != null && _isConnected) {
      _socket?.emit(
        'join_partner_room',
        <String, dynamic>{'partnerId': normalized},
      );
    }
  }

  void joinOrderRoom(String orderId) {
    if (orderId.trim().isEmpty) return;
    _socket?.emit('join_order_tracking', <String, dynamic>{'orderId': orderId});
  }

  void emitPartnerLocation({
    required String orderId,
    required double latitude,
    required double longitude,
    double bearing = 0,
  }) {
    if (_socket == null || !_isConnected) return;
    _socket?.emit('partner:location_update', <String, dynamic>{
      'orderId': orderId,
      'latitude': latitude,
      'longitude': longitude,
      'bearing': bearing,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
    _connectionController.add(false);
  }

  void dispose() {
    disconnect();
    _connectionController.close();
    _orderUpdateController.close();
    _newRequestController.close();
  }
}
