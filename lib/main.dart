import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/services/delivery_push_alert_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeliveryPushAlertService.instance.initialize();
  runApp(const ProviderScope(child: DeliveryApp()));
}
