import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/delivery_dio_client.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../data/delivery_earnings_repository.dart';

final deliveryEarningsRepositoryProvider =
    Provider<DeliveryEarningsRepository>((ref) {
  return DeliveryEarningsRepository(
    dioClient: ref.watch(deliveryDioClientProvider),
  );
});

class DeliveryEarningsState {
  const DeliveryEarningsState({
    this.isLoading = false,
    this.isWithdrawing = false,
    this.selectedPeriod = EarningsPeriod.week,
    this.walletBalance = 1480,
    this.todayEarnings = 640,
    this.weekEarnings = 4320,
    this.monthEarnings = 16850,
    this.todayTrips = 8,
    this.weekTrips = 52,
    this.monthTrips = 214,
    this.dailyBars = const [1240, 1680, 1420, 2010, 1760, 1620, 1810],
    this.transactions = const [],
    this.errorMessage,
  });

  final bool isLoading;
  final bool isWithdrawing;
  final EarningsPeriod selectedPeriod;
  final double walletBalance;
  final double todayEarnings;
  final double weekEarnings;
  final double monthEarnings;
  final int todayTrips;
  final int weekTrips;
  final int monthTrips;
  final List<double> dailyBars;
  final List<PayoutTransaction> transactions;
  final String? errorMessage;

  double get activePeriodTotal {
    switch (selectedPeriod) {
      case EarningsPeriod.today:
        return todayEarnings;
      case EarningsPeriod.week:
        return weekEarnings;
      case EarningsPeriod.month:
        return monthEarnings;
    }
  }

  int get activePeriodTrips {
    switch (selectedPeriod) {
      case EarningsPeriod.today:
        return todayTrips;
      case EarningsPeriod.week:
        return weekTrips;
      case EarningsPeriod.month:
        return monthTrips;
    }
  }

  DeliveryEarningsState copyWith({
    bool? isLoading,
    bool? isWithdrawing,
    EarningsPeriod? selectedPeriod,
    double? walletBalance,
    double? todayEarnings,
    double? weekEarnings,
    double? monthEarnings,
    int? todayTrips,
    int? weekTrips,
    int? monthTrips,
    List<double>? dailyBars,
    List<PayoutTransaction>? transactions,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DeliveryEarningsState(
      isLoading: isLoading ?? this.isLoading,
      isWithdrawing: isWithdrawing ?? this.isWithdrawing,
      selectedPeriod: selectedPeriod ?? this.selectedPeriod,
      walletBalance: walletBalance ?? this.walletBalance,
      todayEarnings: todayEarnings ?? this.todayEarnings,
      weekEarnings: weekEarnings ?? this.weekEarnings,
      monthEarnings: monthEarnings ?? this.monthEarnings,
      todayTrips: todayTrips ?? this.todayTrips,
      weekTrips: weekTrips ?? this.weekTrips,
      monthTrips: monthTrips ?? this.monthTrips,
      dailyBars: dailyBars ?? this.dailyBars,
      transactions: transactions ?? this.transactions,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final deliveryEarningsProvider =
    StateNotifierProvider<DeliveryEarningsNotifier, DeliveryEarningsState>(
        (ref) {
  return DeliveryEarningsNotifier(
    ref.watch(deliveryEarningsRepositoryProvider),
  );
});

class DeliveryEarningsNotifier extends StateNotifier<DeliveryEarningsState> {
  DeliveryEarningsNotifier(this._repo) : super(const DeliveryEarningsState());

  final DeliveryEarningsRepository _repo;
  bool _hasLoaded = false;

  Future<void> loadEarnings({bool force = false}) async {
    if (_hasLoaded && !force) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final snap = await _repo.fetchEarnings();
      if (!mounted) return;
      _hasLoaded = true;
      state = state.copyWith(
        isLoading: false,
        walletBalance: snap.walletBalance,
        todayEarnings: snap.todayEarnings,
        weekEarnings: snap.weekEarnings,
        monthEarnings: snap.monthEarnings,
        todayTrips: snap.todayTrips,
        weekTrips: snap.weekTrips,
        monthTrips: snap.monthTrips,
        dailyBars: snap.dailyBars,
        transactions: snap.transactions,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
    }
  }

  void selectPeriod(EarningsPeriod period) {
    state = state.copyWith(selectedPeriod: period);
  }

  void creditDeliveryEarning({
    required String orderNumber,
    required double amount,
    required String subtitle,
  }) {
    final txn = PayoutTransaction(
      id: 'txn_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Order #$orderNumber Payout',
      subtitle: subtitle,
      amount: amount,
      isCredit: true,
      timeLabel: 'Just now',
    );
    state = state.copyWith(
      walletBalance: state.walletBalance + amount,
      todayEarnings: state.todayEarnings + amount,
      weekEarnings: state.weekEarnings + amount,
      monthEarnings: state.monthEarnings + amount,
      todayTrips: state.todayTrips + 1,
      weekTrips: state.weekTrips + 1,
      monthTrips: state.monthTrips + 1,
      transactions: [txn, ...state.transactions],
    );
  }

  Future<bool> withdraw({
    required double amount,
    required String methodLabel,
  }) async {
    if (amount <= 0 || amount > state.walletBalance) return false;
    state = state.copyWith(isWithdrawing: true, clearError: true);
    try {
      await _repo.withdraw(amount: amount, methodLabel: methodLabel);
      if (!mounted) return false;
      final txn = PayoutTransaction(
        id: 'wd_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Payout Withdrawal',
        subtitle: methodLabel,
        amount: amount,
        isCredit: false,
        timeLabel: 'Just now',
      );
      state = state.copyWith(
        isWithdrawing: false,
        walletBalance: state.walletBalance - amount,
        transactions: [txn, ...state.transactions],
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      state = state.copyWith(
        isWithdrawing: false,
        errorMessage: e is DeliveryApiException ? e.message : e.toString(),
      );
      return false;
    }
  }
}
