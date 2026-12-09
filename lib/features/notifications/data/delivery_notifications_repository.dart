import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';

class RiderNotificationItem {
  const RiderNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.category,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final String category; // 'order', 'payout', 'system'
  final bool isRead;

  factory RiderNotificationItem.fromJson(Map<String, dynamic> json) {
    return RiderNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notification',
      body: json['body']?.toString() ?? json['message']?.toString() ?? '',
      timeLabel: json['timeLabel']?.toString() ?? 'Just now',
      category: json['category']?.toString() ?? 'system',
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  RiderNotificationItem copyWith({bool? isRead}) {
    return RiderNotificationItem(
      id: id,
      title: title,
      body: body,
      timeLabel: timeLabel,
      category: category,
      isRead: isRead ?? this.isRead,
    );
  }
}

class DeliveryNotificationsRepository {
  DeliveryNotificationsRepository({required DeliveryDioClient dioClient})
      : _dio = dioClient;

  final DeliveryDioClient _dio;

  static const List<RiderNotificationItem> sampleNotifications = [
    RiderNotificationItem(
      id: 'n_1',
      title: 'Peak Hour Express Surge Active',
      body:
          'Earn +₹15 extra per express drop between 12 PM – 3 PM in Ranchi zones.',
      timeLabel: '10 mins ago',
      category: 'order',
    ),
    RiderNotificationItem(
      id: 'n_2',
      title: 'Order #MODAR-90388 Settled',
      body: '₹70.00 has been credited to your ModaRappid Partner Wallet.',
      timeLabel: '1 hr ago',
      category: 'payout',
    ),
    RiderNotificationItem(
      id: 'n_3',
      title: 'KYC Documents Verified',
      body: 'Your Driving License, Vehicle RC, and UPI payout ID are active.',
      timeLabel: 'Yesterday',
      category: 'system',
      isRead: true,
    ),
  ];

  Future<List<RiderNotificationItem>> fetchNotifications() async {
    try {
      final response =
          await _dio.get<dynamic>(DeliveryApiConstants.notifications);
      final data = response.data;
      final List<dynamic> list;
      if (data is Map<String, dynamic> && data['data'] is List) {
        list = data['data'] as List<dynamic>;
      } else if (data is List) {
        list = data;
      } else {
        list = const [];
      }
      return list
          .whereType<Map<String, dynamic>>()
          .map(RiderNotificationItem.fromJson)
          .toList();
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    return sampleNotifications;
  }

  Future<void> markRead(String notificationId) async {
    try {
      await _dio.patch<dynamic>(
        '${DeliveryApiConstants.notifications}/$notificationId/read',
      );
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.patch<dynamic>(
        '${DeliveryApiConstants.notifications}/read-all',
      );
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
  }
}
