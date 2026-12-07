import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final deliveryNotificationsProvider = StateNotifierProvider<
    DeliveryNotificationsNotifier, List<RiderNotificationItem>>((ref) {
  return DeliveryNotificationsNotifier();
});

class DeliveryNotificationsNotifier
    extends StateNotifier<List<RiderNotificationItem>> {
  DeliveryNotificationsNotifier()
      : super(const [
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
            body:
                'Your Driving License, Vehicle RC, and UPI payout ID are active.',
            timeLabel: 'Yesterday',
            category: 'system',
            isRead: true,
          ),
        ]);

  void markRead(String id) {
    state = [
      for (final n in state) n.id == id ? n.copyWith(isRead: true) : n,
    ];
  }

  void markAllRead() {
    state = [for (final n in state) n.copyWith(isRead: true)];
  }
}
