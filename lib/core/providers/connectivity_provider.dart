import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Watches network connectivity status cleanly via `connectivity_plus`.
class ConnectivityNotifier extends StateNotifier<bool> {
  ConnectivityNotifier() : super(true);

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  void startListening() {
    if (_subscription != null) return;
    try {
      _subscription = Connectivity().onConnectivityChanged.listen(
        (results) {
          if (!mounted) return;
          final connected =
              results.isNotEmpty && !results.every((r) => r == ConnectivityResult.none);
          state = connected;
        },
        onError: (_) {},
      );
    } catch (_) {
      // Ignore on unsupported/test environments without plugin channel.
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Live device online flag (defaults `true`; easily overridable in tests).
final isDeviceOnlineProvider =
    StateNotifierProvider<ConnectivityNotifier, bool>((ref) {
  return ConnectivityNotifier();
});
