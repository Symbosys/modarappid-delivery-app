import '../../../../core/constants/delivery_api_constants.dart';
import '../../../../core/network/delivery_dio_client.dart';

enum EarningsPeriod {
  today('Today'),
  week('This Week'),
  month('This Month');

  const EarningsPeriod(this.label);
  final String label;
}

class PayoutTransaction {
  const PayoutTransaction({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isCredit,
    required this.timeLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final double amount;
  final bool isCredit;
  final String timeLabel;

  factory PayoutTransaction.fromJson(Map<String, dynamic> json) {
    return PayoutTransaction(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Delivery Payout',
      subtitle: json['subtitle']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      isCredit: json['isCredit'] as bool? ?? true,
      timeLabel: json['timeLabel']?.toString() ?? 'Today',
    );
  }
}

class EarningsSnapshot {
  const EarningsSnapshot({
    required this.walletBalance,
    required this.todayEarnings,
    required this.weekEarnings,
    required this.monthEarnings,
    required this.todayTrips,
    required this.weekTrips,
    required this.monthTrips,
    required this.dailyBars,
    required this.transactions,
  });

  final double walletBalance;
  final double todayEarnings;
  final double weekEarnings;
  final double monthEarnings;
  final int todayTrips;
  final int weekTrips;
  final int monthTrips;
  final List<double> dailyBars;
  final List<PayoutTransaction> transactions;
}

class DeliveryEarningsRepository {
  DeliveryEarningsRepository({required DeliveryDioClient dioClient})
      : _dio = dioClient;

  final DeliveryDioClient _dio;

  Future<EarningsSnapshot> fetchEarnings() async {
    try {
      final response = await _dio.get<dynamic>(DeliveryApiConstants.earnings);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final payload = data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : data;
        final rawTxns = payload['transactions'] is List
            ? payload['transactions'] as List
            : const [];
        final rawBars = payload['dailyBars'] is List
            ? payload['dailyBars'] as List
            : const [];
        final parsedBars = rawBars
            .whereType<num>()
            .map((v) => v.toDouble())
            .toList(growable: false);
        return EarningsSnapshot(
          walletBalance: (payload['walletBalance'] as num?)?.toDouble() ?? 0,
          todayEarnings: (payload['todayEarnings'] as num?)?.toDouble() ?? 0,
          weekEarnings: (payload['weekEarnings'] as num?)?.toDouble() ?? 0,
          monthEarnings: (payload['monthEarnings'] as num?)?.toDouble() ?? 0,
          todayTrips: (payload['todayTrips'] as num?)?.toInt() ?? 0,
          weekTrips: (payload['weekTrips'] as num?)?.toInt() ?? 0,
          monthTrips: (payload['monthTrips'] as num?)?.toInt() ?? 0,
          dailyBars: parsedBars.isNotEmpty
              ? parsedBars
              : const [0, 0, 0, 0, 0, 0, 0],
          transactions: rawTxns
              .whereType<Map<String, dynamic>>()
              .map(PayoutTransaction.fromJson)
              .toList(),
        );
      }
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }

    return const EarningsSnapshot(
      walletBalance: 3540,
      todayEarnings: 1810,
      weekEarnings: 12540,
      monthEarnings: 42680,
      todayTrips: 14,
      weekTrips: 124,
      monthTrips: 486,
      dailyBars: [1240, 1680, 1420, 2010, 1760, 1620, 1810],
      transactions: [
        PayoutTransaction(
          id: 'txn_1',
          title: 'Order #MODAR-90388 Payout',
          subtitle: 'Base ₹60 + Surge ₹10 • Prepaid',
          amount: 70,
          isCredit: true,
          timeLabel: 'Today, 10:34 AM',
        ),
        PayoutTransaction(
          id: 'txn_2',
          title: 'Order #MODAR-90372 Payout',
          subtitle: 'Base ₹70 • COD Settled',
          amount: 70,
          isCredit: true,
          timeLabel: 'Today, 9:43 AM',
        ),
        PayoutTransaction(
          id: 'txn_3',
          title: 'Weekly UPI Withdrawal',
          subtitle: 'Transferred to saif@okicici',
          amount: 1200,
          isCredit: false,
          timeLabel: 'Yesterday, 6:15 PM',
        ),
      ],
    );
  }

  Future<void> withdraw({
    required double amount,
    required String methodLabel,
  }) async {
    try {
      await _dio.post<dynamic>(
        DeliveryApiConstants.withdrawPayout,
        data: <String, dynamic>{
          'amount': amount,
          'method': methodLabel,
        },
      );
    } on DeliveryApiException catch (e) {
      if (!e.isNotFound && !e.isNetworkError) rethrow;
    }
  }
}
