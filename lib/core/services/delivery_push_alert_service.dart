import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../constants/delivery_api_constants.dart';
import '../network/delivery_dio_client.dart';

const String kRiderOrderRingChannelId = 'rider_order_ring_v2';
const String kRiderOrderVisualChannelId = 'rider_order_visual';
const int _kRiderRingNotificationId = 9901;

final FlutterLocalNotificationsPlugin _riderBgNotifications =
    FlutterLocalNotificationsPlugin();

/// Top-level FCM background isolate handler for Delivery Partner App.
@pragma('vm:entry-point')
Future<void> deliveryFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await _riderBgNotifications.initialize(initSettings);

  final androidPlugin = _riderBgNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await androidPlugin?.deleteNotificationChannel('rider_order_ring');
  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      kRiderOrderRingChannelId,
      'Incoming Delivery Offers',
      description: 'Urgent ringing alerts for nearby 30-min pickup offers',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('order_ring'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ),
  );

  // When FCM carries a notification payload, Android OS displays & plays the
  // custom channel sound directly even when the app was swiped from Recents.
  if (message.notification != null) {
    return;
  }

  final data = message.data;
  final title =
      message.notification?.title ?? data['title']?.toString() ?? 'New Pickup Order!';
  final body = message.notification?.body ??
      data['body']?.toString() ??
      'Tap to view and accept this 30-min delivery offer.';

  await _riderBgNotifications.show(
    _kRiderRingNotificationId,
    title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        kRiderOrderRingChannelId,
        'Incoming Delivery Offers',
        channelDescription: 'Urgent ringing alerts for nearby 30-min pickup offers',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('order_ring'),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.call,
        visibility: NotificationVisibility.public,
        // Android FLAG_INSISTENT (4) loops the custom ringtone until tapped/dismissed.
        additionalFlags: Int32List.fromList(<int>[4]),
      ),
    ),
  );
}

/// Manages FCM initialization, device token registration, persistent ringing
/// notifications, and foreground AudioPlayer ringing for Delivery Partner offers.
class DeliveryPushAlertService {
  DeliveryPushAlertService._();

  static final DeliveryPushAlertService instance = DeliveryPushAlertService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  AudioPlayer? _audioPlayer;
  bool _initialized = false;
  bool _isRinging = false;
  bool _isStartingRing = false;
  int _ringSessionId = 0;
  String? _lastSyncedToken;

  final StreamController<Map<String, dynamic>> _incomingOfferController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get incomingOfferStream =>
      _incomingOfferController.stream;

  bool get isRinging => _isRinging;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  Future<void> initialize() async {
    if (_initialized || _isWidgetTest || kIsWeb) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
    } catch (_) {
      return;
    }

    FirebaseMessaging.onBackgroundMessage(deliveryFirebaseBackgroundHandler);

    try {
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (_) => stopRinging(),
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.deleteNotificationChannel('rider_order_ring');
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          kRiderOrderRingChannelId,
          'Incoming Delivery Offers',
          description: 'Urgent ringing alerts for nearby 30-min pickup offers',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('order_ring'),
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          kRiderOrderVisualChannelId,
          'Delivery Offer Heads-Up Alerts',
          description: 'Visual alerts while app is open and ringing in-app',
          importance: Importance.high,
          playSound: false,
          enableVibration: true,
        ),
      );

      await androidPlugin?.requestNotificationsPermission();

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        sound: true,
        badge: true,
      );

      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null) {
        await stopRinging();
        final initData = Map<String, dynamic>.from(initialMsg.data);
        if (initData.isNotEmpty) {
          _incomingOfferController.add(initData);
        }
      }

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final data = Map<String, dynamic>.from(message.data);
        final title = message.notification?.title ??
            data['title']?.toString() ??
            'New Pickup Order!';
        final body = message.notification?.body ??
            data['body']?.toString() ??
            'A nearby store order is ready for pickup.';
        final isOffer = (data['type']?.toString() ?? '') == 'DISPATCH_OFFER' ||
            title.toLowerCase().contains('pickup');

        if (isOffer) {
          if (data['ring'] != 'false') {
            startRinging();
          }
          _incomingOfferController.add(data);
        }
        // In foreground AudioPlayer loops the ringtone; keep system banner silent
        // to avoid a second overlapping Android FLAG_INSISTENT ringer.
        showForegroundNotification(
          title: title,
          body: body,
          insistent: false,
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) async {
        await stopRinging();
        final data = Map<String, dynamic>.from(msg.data);
        if (data.isNotEmpty) {
          _incomingOfferController.add(data);
        }
      });
    } catch (_) {
      // Non-fatal on headless/non-Play-Services environments
    }
  }

  Future<void> syncTokenWithBackend(DeliveryDioClient dioClient) async {
    if (_isWidgetTest || kIsWeb) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty && token != _lastSyncedToken) {
        await dioClient.patch<dynamic>(
          DeliveryApiConstants.fcmToken,
          data: <String, dynamic>{'fcmToken': token.trim()},
        );
        _lastSyncedToken = token.trim();
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        if (newToken.trim().isEmpty || newToken == _lastSyncedToken) return;
        try {
          await dioClient.patch<dynamic>(
            DeliveryApiConstants.fcmToken,
            data: <String, dynamic>{'fcmToken': newToken.trim()},
          );
          _lastSyncedToken = newToken.trim();
        } catch (_) {}
      });
    } catch (_) {}
  }

  Future<void> showForegroundNotification({
    required String title,
    required String body,
    bool insistent = false,
  }) async {
    if (_isWidgetTest || kIsWeb) return;
    try {
      await _localNotifications.show(
        _kRiderRingNotificationId,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            insistent ? kRiderOrderRingChannelId : kRiderOrderVisualChannelId,
            insistent
                ? 'Incoming Delivery Offers'
                : 'Delivery Offer Heads-Up Alerts',
            channelDescription:
                'Urgent ringing alerts for nearby 30-min pickup offers',
            importance: insistent ? Importance.max : Importance.high,
            priority: insistent ? Priority.max : Priority.high,
            playSound: insistent,
            sound: insistent
                ? const RawResourceAndroidNotificationSound('order_ring')
                : null,
            audioAttributesUsage: insistent
                ? AudioAttributesUsage.alarm
                : AudioAttributesUsage.notification,
            additionalFlags:
                insistent ? Int32List.fromList(<int>[4]) : null,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> startRinging() async {
    if (_isWidgetTest || _isRinging || _isStartingRing) return;
    _isRinging = true;
    _isStartingRing = true;
    final session = ++_ringSessionId;
    try {
      final stale = _audioPlayer;
      _audioPlayer = null;
      if (stale != null) {
        try {
          await stale.stop();
          await stale.dispose();
        } catch (_) {}
      }

      final player = AudioPlayer();
      _audioPlayer = player;
      await player.setReleaseMode(ReleaseMode.loop);
      if (!_isRinging || session != _ringSessionId) {
        await player.dispose();
        if (_audioPlayer == player) _audioPlayer = null;
        return;
      }

      await player.setVolume(1.0);
      if (!_isRinging || session != _ringSessionId) {
        await player.dispose();
        if (_audioPlayer == player) _audioPlayer = null;
        return;
      }

      await player.play(AssetSource('sounds/order_ring.mp3'));
      if (!_isRinging || session != _ringSessionId) {
        await player.stop();
        await player.dispose();
        if (_audioPlayer == player) _audioPlayer = null;
      }
    } catch (_) {
      _isRinging = false;
    } finally {
      _isStartingRing = false;
    }
  }

  Future<void> stopRinging() async {
    _isRinging = false;
    _isStartingRing = false;
    _ringSessionId++;

    final player = _audioPlayer;
    _audioPlayer = null;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.release();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }

    if (!_isWidgetTest && !kIsWeb) {
      try {
        await _localNotifications.cancel(_kRiderRingNotificationId);
      } catch (_) {}
      try {
        await _localNotifications.cancelAll();
      } catch (_) {}
    }
  }
}
