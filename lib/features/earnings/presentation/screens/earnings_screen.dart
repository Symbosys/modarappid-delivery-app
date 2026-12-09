import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../../../notifications/presentation/providers/delivery_notifications_provider.dart';
import '../../../orders/presentation/providers/delivery_orders_provider.dart';
import '../../data/delivery_earnings_repository.dart';
import '../providers/delivery_earnings_provider.dart';
import '../widgets/earnings_hero_and_chart.dart';

/// My Earnings Screen matching ModaRappid's modern purple/lavender UI with hero
/// total card, 4-column performance strip, 7-day chart & payout actions.
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  int? _userSelectedDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(deliveryEarningsProvider.notifier).loadEarnings();
      }
    });
  }

  String _formatInr(double amount) {
    final rounded = amount.round().toString();
    if (rounded.length <= 3) return rounded;
    final lastThree = rounded.substring(rounded.length - 3);
    final leading = rounded.substring(0, rounded.length - 3);
    return '$leading,$lastThree';
  }

  int _peakDayIndex(List<double> bars) {
    if (bars.isEmpty) return 3;
    int bestIndex = 0;
    double bestValue = bars.first;
    for (int i = 1; i < bars.length; i++) {
      if (bars[i] > bestValue) {
        bestValue = bars[i];
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  Future<void> _refreshAll() async {
    await ref.read(deliveryEarningsProvider.notifier).loadEarnings(force: true);
  }

  void _openQuickMenu(BuildContext context, DeliveryDashboardState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rider Quick Menu',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: Icon(
                  state.isOnline
                      ? Icons.power_settings_new_rounded
                      : Icons.flash_on_rounded,
                  color: state.isOnline ? AppColors.online : AppColors.primary,
                ),
                title: Text(state.isOnline ? 'Go Offline' : 'Go Online'),
                onTap: () {
                  Navigator.pop(ctx);
                  ref
                      .read(deliveryDashboardProvider.notifier)
                      .toggleDutyStatus(!state.isOnline);
                },
              ),
              ListTile(
                leading: const Icon(Icons.home_outlined, color: AppColors.primary),
                title: const Text('Duty Dashboard'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(RoutePaths.dashboard);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.badge_outlined, color: AppColors.primary),
                title: const Text('Vehicle & KYC'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RoutePaths.vehicleKyc);
                },
              ),
              ListTile(
                leading: const Icon(Icons.headset_mic_outlined,
                    color: AppColors.primary),
                title: const Text('Rider Support & SOS'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push(RoutePaths.support);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEarningsInfoDialog(DeliveryEarningsState state) {
    final avgPerTrip = state.activePeriodTrips > 0
        ? (state.activePeriodTotal / state.activePeriodTrips).round()
        : 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          '${state.selectedPeriod.label} Breakdown',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Earned: ₹${_formatInr(state.activePeriodTotal)}'),
            const SizedBox(height: 6),
            Text('Completed Deliveries: ${state.activePeriodTrips}'),
            const SizedBox(height: 6),
            Text('Average Payout / Trip: ₹$avgPerTrip'),
            const SizedBox(height: 6),
            const Text(
              'Includes base trip fare, surge bonuses, and settled COD credits.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openWithdrawSheet(double maxBalance) {
    if (maxBalance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No withdrawable balance available right now.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final amountController =
        TextEditingController(text: maxBalance.round().toString());
    String selectedMethod = 'Bank IMPS';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Withdraw Payout',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Available Balance: ₹${_formatInr(maxBalance)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Withdrawal Amount (₹)',
                    hintText: 'Enter amount',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['Bank IMPS', 'UPI Transfer'].map((method) {
                    final selected = selectedMethod == method;
                    return ChoiceChip(
                      label: Text(method),
                      selected: selected,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setSheetState(() => selectedMethod = method),
                      selectedColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountController.text.trim()) ?? 0;
                    if (amount <= 0 || amount > maxBalance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enter a valid amount within balance'),
                          backgroundColor: AppColors.danger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    final ok = await ref
                        .read(deliveryEarningsProvider.notifier)
                        .withdraw(amount: amount, methodLabel: selectedMethod);
                    if (!mounted) return;
                    if (ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '₹${amount.round()} payout requested via $selectedMethod',
                          ),
                          backgroundColor: AppColors.online,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  child: const Text('Confirm Withdrawal'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openHistorySheet(List<PayoutTransaction> transactions) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Earnings History',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (transactions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'No payout transactions recorded yet.',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: transactions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _TransactionTile(txn: transactions[i]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DeliveryEarningsState>(deliveryEarningsProvider, (prev, next) {
      final msg = next.errorMessage;
      if (msg != null && msg.isNotEmpty && msg != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });
    ref.listen<DeliveryDashboardState>(deliveryDashboardProvider, (prev, next) {
      final msg = next.errorMessage;
      if (msg != null && msg.isNotEmpty && msg != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final state = ref.watch(deliveryEarningsProvider);
    final dashState = ref.watch(deliveryDashboardProvider);
    final ordersState = ref.watch(deliveryOrdersProvider);
    final unreadCount = ref
        .watch(deliveryNotificationsProvider)
        .where((n) => !n.isRead)
        .length;

    final completedCount = state.activePeriodTrips;
    final cancelledCount = ordersState.cancelledOrders.length;
    final totalOrdersCount = completedCount + cancelledCount;
    final highlightedDay = _userSelectedDay ?? _peakDayIndex(state.dailyBars);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopHeader(unreadCount: unreadCount, dashState: dashState),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _refreshAll,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Earnings',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildHeroEarningsCard(state),
                      const SizedBox(height: 12),
                      _buildStatsStripCard(
                        totalOrders: totalOrdersCount,
                        completed: completedCount,
                        cancelled: cancelledCount,
                        acceptanceRate: dashState.acceptanceRate,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Earnings Overview',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          PopupMenuButton<EarningsPeriod>(
                            initialValue: state.selectedPeriod,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            onSelected: (period) => ref
                                .read(deliveryEarningsProvider.notifier)
                                .selectPeriod(period),
                            itemBuilder: (_) => EarningsPeriod.values
                                .map(
                                  (period) => PopupMenuItem<EarningsPeriod>(
                                    value: period,
                                    child: Text(
                                      period.label,
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 13,
                                        fontWeight:
                                            period == state.selectedPeriod
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                        color: period == state.selectedPeriod
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFE4DFF2),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.selectedPeriod.label,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      EarningsWeeklyBarChart(
                        bars: state.dailyBars,
                        selectedDayIndex: highlightedDay,
                        onSelectDay: (idx) =>
                            setState(() => _userSelectedDay = idx),
                      ),
                      const SizedBox(height: 18),
                      _buildActionRowsCard(state),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader({
    required int unreadCount,
    required DeliveryDashboardState dashState,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          _HeaderIconCircle(
            onTap: () => _openQuickMenu(context, dashState),
            child: const Icon(
              Icons.menu_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
          const Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ModaCompactPartnerBrand(useScooterMark: true),
              ),
            ),
          ),
          _HeaderIconCircle(
            onTap: () => context.push(RoutePaths.notifications),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroEarningsCard(DeliveryEarningsState state) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6B1FA8),
            Color(0xFF7C3AED),
            Color(0xFF9333EA),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -30,
              child: Container(
                width: 136,
                height: 136,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 48,
              bottom: -44,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Total Earnings',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.94),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => _showEarningsInfoDialog(state),
                                child: Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '₹${_formatInr(state.activePeriodTotal)}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 31,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '+12% from last week',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const EarningsWalletIllustration(width: 106, height: 88),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsStripCard({
    required int totalOrders,
    required int completed,
    required int cancelled,
    required int acceptanceRate,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE6F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1626).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _StatCell(
            icon: Icons.shopping_bag_outlined,
            value: '$totalOrders',
            label: 'Total Orders',
          ),
          _verticalDivider(),
          _StatCell(
            icon: Icons.check_circle_outline_rounded,
            value: '$completed',
            label: 'Completed',
          ),
          _verticalDivider(),
          _StatCell(
            icon: Icons.cancel_outlined,
            value: '$cancelled',
            label: 'Cancelled',
          ),
          _verticalDivider(),
          _StatCell(
            icon: Icons.access_time_rounded,
            value: '$acceptanceRate%',
            label: 'Acceptance Rate',
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 44,
      color: const Color(0xFFEDE9F6),
    );
  }

  Widget _buildActionRowsCard(DeliveryEarningsState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAE6F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1626).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _ActionListRow(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Available Balance',
            subtitle: 'Withdraw anytime',
            trailing: Text(
              '₹${_formatInr(state.walletBalance)}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            onTap: () => _openWithdrawSheet(state.walletBalance),
          ),
          const Divider(height: 1, color: Color(0xFFF1EFF7)),
          _ActionListRow(
            icon: Icons.account_balance_outlined,
            title: 'Withdraw to Bank',
            subtitle: 'Transfer earnings to your bank account',
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onTap: () => _openWithdrawSheet(state.walletBalance),
          ),
          const Divider(height: 1, color: Color(0xFFF1EFF7)),
          _ActionListRow(
            icon: Icons.description_outlined,
            title: 'Earnings History',
            subtitle: 'View all your earnings, orders & payouts',
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onTap: () => _openHistorySheet(state.transactions),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconCircle extends StatelessWidget {
  const _HeaderIconCircle({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A1626).withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: AppColors.primary),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionListRow extends StatelessWidget {
  const _ActionListRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.txn});

  final PayoutTransaction txn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: txn.isCredit
                  ? AppColors.onlineSurface
                  : AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              txn.isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: txn.isCredit ? AppColors.online : AppColors.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${txn.subtitle} • ${txn.timeLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${txn.isCredit ? '+' : '-'}₹${txn.amount.round()}',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: txn.isCredit ? AppColors.online : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
