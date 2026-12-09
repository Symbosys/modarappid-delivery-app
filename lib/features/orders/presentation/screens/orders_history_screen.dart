import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../dashboard/data/models/delivery_order_models.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../../../notifications/presentation/providers/delivery_notifications_provider.dart';
import '../providers/delivery_orders_provider.dart';
import '../widgets/order_card_artwork.dart';

/// Orders Screen matching ModaRappid's modern lavender/white UI with Active,
/// Upcoming, Completed & Cancelled filter pills and rich route mini-map cards.
class OrdersHistoryScreen extends ConsumerStatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  ConsumerState<OrdersHistoryScreen> createState() =>
      _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends ConsumerState<OrdersHistoryScreen> {
  int _selectedTab = 0; // 0: Active, 1: Upcoming, 2: Completed, 3: Cancelled

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(deliveryOrdersProvider.notifier).loadOrders();
      }
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      ref.read(deliveryOrdersProvider.notifier).loadOrders(),
      ref.read(deliveryDashboardProvider.notifier).loadDashboard(),
    ]);
  }

  Future<void> _handleAcceptOrder(
    DeliveryOrderTask order, {
    required bool isOnline,
  }) async {
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please go Online first to accept orders'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Go Online',
            textColor: Colors.white,
            onPressed: () {
              ref.read(deliveryDashboardProvider.notifier).toggleDutyStatus(true);
            },
          ),
        ),
      );
      return;
    }

    final accepted =
        await ref.read(deliveryDashboardProvider.notifier).acceptOrder(order);
    if (!mounted || accepted == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Accepted #${accepted.orderNumber}! Head to ${accepted.storeName}.',
        ),
        backgroundColor: AppColors.online,
        behavior: SnackBarBehavior.floating,
      ),
    );
    context.push(
      RoutePaths.activeDelivery.replaceAll(':orderId', accepted.orderId),
    );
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
                leading: const Icon(Icons.badge_outlined, color: AppColors.primary),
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

  void _openOrderDetail(DeliveryOrderTask order) {
    if (order.stage.isActiveTrip) {
      context.push(
        RoutePaths.activeDelivery.replaceAll(':orderId', order.orderId),
      );
    } else {
      context.push(
        RoutePaths.tripDetails.replaceAll(':orderId', order.orderId),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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

    final dashState = ref.watch(deliveryDashboardProvider);
    final ordersState = ref.watch(deliveryOrdersProvider);
    final unreadCount = ref
        .watch(deliveryNotificationsProvider)
        .where((n) => !n.isRead)
        .length;

    final activeOrder = dashState.activeOrder;
    final activeList = <DeliveryOrderTask>[
      ?activeOrder,
      for (final o in dashState.availableOrders)
        if (activeOrder == null || o.orderId != activeOrder.orderId) o,
    ];
    final activeIds = activeList.map((o) => o.orderId).toSet();
    final upcomingList = ordersState.upcomingOrders
        .where((o) => !activeIds.contains(o.orderId))
        .toList();
    final completedList = ordersState.completedOrders;
    final cancelledList = ordersState.cancelledOrders;

    final currentList = switch (_selectedTab) {
      0 => activeList,
      1 => upcomingList,
      2 => completedList,
      _ => cancelledList,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5FC),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopHeader(
              unreadCount: unreadCount,
              dashState: dashState,
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text(
                'My Orders',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  _FilterPillTab(
                    flex: 10,
                    label: 'Active (${activeList.length})',
                    isSelected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  const SizedBox(width: 7),
                  _FilterPillTab(
                    flex: 12,
                    label: 'Upcoming (${upcomingList.length})',
                    isSelected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                  const SizedBox(width: 7),
                  _FilterPillTab(
                    flex: 10,
                    label: 'Completed',
                    isSelected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                  const SizedBox(width: 7),
                  _FilterPillTab(
                    flex: 10,
                    label: 'Cancelled',
                    isSelected: _selectedTab == 3,
                    onTap: () => setState(() => _selectedTab = 3),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _refreshAll,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (currentList.isEmpty)
                      DeliveryStateCard(
                        icon: Icons.inventory_2_outlined,
                        title: switch (_selectedTab) {
                          0 => 'No Active Orders',
                          1 => 'No Upcoming Orders',
                          2 => 'No Completed Orders Yet',
                          _ => 'No Cancelled Orders',
                        },
                        message: _selectedTab == 0
                            ? 'Stay Online on Duty Home or pull down to see nearby pickups.'
                            : 'Orders in this category will appear here.',
                      )
                    else
                      for (int i = 0; i < currentList.length; i++) ...[
                        _OrderDetailCard(
                          order: currentList[i],
                          index: i,
                          onOpenDetail: () => _openOrderDetail(currentList[i]),
                          onAccept: () => _handleAcceptOrder(
                            currentList[i],
                            isOnline: dashState.isOnline,
                          ),
                        ),
                        if (i < currentList.length - 1)
                          const SizedBox(height: 14),
                      ],
                  ],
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

class _FilterPillTab extends StatelessWidget {
  const _FilterPillTab({
    required this.flex,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final int flex;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFF8B35F6), Color(0xFF6D28D9)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            color: isSelected ? null : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: isSelected
                ? null
                : Border.all(color: const Color(0xFFE7E2F4)),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.24),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF241E38),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderDetailCard extends StatelessWidget {
  const _OrderDetailCard({
    required this.order,
    required this.index,
    required this.onOpenDetail,
    required this.onAccept,
  });

  final DeliveryOrderTask order;
  final int index;
  final VoidCallback onOpenDetail;
  final VoidCallback onAccept;

  String _formatInr(double amount) {
    final rounded = amount.round().toString();
    if (rounded.length <= 3) return rounded;
    final lastThree = rounded.substring(rounded.length - 3);
    final leading = rounded.substring(0, rounded.length - 3);
    return '$leading,$lastThree';
  }

  @override
  Widget build(BuildContext context) {
    final isActiveTrip = order.stage.isActiveTrip;
    final isReadyForPickup = order.stage == DeliveryOrderStage.readyForPickup;
    final isDelivered = order.stage == DeliveryOrderStage.delivered;

    final itemCount = order.totalItemCount > 0 ? order.totalItemCount : 1;
    final dropLine =
        '${order.dropArea}, ${order.dropCity}${order.dropPincode.isNotEmpty ? ' - ${order.dropPincode}' : ''}';

    final statusBg = isActiveTrip
        ? const Color(0xFFFEF3C7)
        : isReadyForPickup
            ? const Color(0xFFE0F2FE)
            : isDelivered
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2);
    final statusFg = isActiveTrip
        ? const Color(0xFF9A5B13)
        : isReadyForPickup
            ? const Color(0xFF0369A1)
            : isDelivered
                ? const Color(0xFF15803D)
                : const Color(0xFFB91C1C);
    final statusIcon = isActiveTrip || isReadyForPickup
        ? Icons.two_wheeler_rounded
        : isDelivered
            ? Icons.check_circle_outline_rounded
            : Icons.cancel_outlined;
    final statusLabel = isActiveTrip
        ? 'In Progress'
        : isReadyForPickup
            ? 'Pickup Pending'
            : isDelivered
                ? 'Delivered'
                : 'Cancelled';

    final etaLabel = isDelivered
        ? 'Earned ₹${order.totalTripPayout.round()}'
        : order.stage == DeliveryOrderStage.cancelled
            ? 'Trip Cancelled'
            : '~ ${order.estimatedMinutes} mins${isActiveTrip ? ' left' : ''}';

    return InkWell(
      onTap: onOpenDetail,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Order ID badge + Stage badge + ETA rose pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 7,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8B35F6), Color(0xFF6D28D9)],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '#${order.orderNumber}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, size: 13.5, color: statusFg),
                              const SizedBox(width: 4),
                              Text(
                                statusLabel,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: statusFg,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 4,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEEFEF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isDelivered
                                ? Icons.account_balance_wallet_outlined
                                : Icons.access_time_rounded,
                            size: 13,
                            color: const Color(0xFFC53030),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            etaLabel,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFC53030),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Row 2: Storefront thumbnail + Store info + Circular Chevron
            Row(
              children: [
                OrderStorefrontThumbnail(storeName: order.storeName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.pickupDistanceKm.toStringAsFixed(1)} km from you',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$itemCount ${itemCount == 1 ? 'Item' : 'Items'} • ₹${_formatInr(order.orderTotal)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE5E0F2)),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Row 3: Vertical dashed Pickup/Deliver timeline + Right Mini Map
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          const SizedBox(height: 2),
                          Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryBright,
                                width: 3,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 2,
                            height: 24,
                            child: CustomPaint(
                              painter: _VerticalDashedLinePainter(),
                            ),
                          ),
                          const Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: AppColors.online,
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pickup: ${order.storeName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              order.storeAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Deliver to: ${order.customerName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              dropLine,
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
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                OrderRouteMiniMap(seed: index),
              ],
            ),
            const SizedBox(height: 12),

            // Row 4: Full-width bottom action button
            if (isActiveTrip)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onOpenDetail,
                    borderRadius: BorderRadius.circular(12),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.near_me_outlined,
                            size: 17,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.stage == DeliveryOrderStage.partnerAssigned
                                ? 'Navigate to Pickup'
                                : 'Navigate to Customer',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else if (isReadyForPickup)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: onAccept,
                  icon: const Icon(
                    Icons.check_rounded,
                    size: 17,
                    color: AppColors.primaryDark,
                  ),
                  label: const Text(
                    'Accept Order',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFC4B5FD), width: 1.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton(
                  onPressed: onOpenDetail,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.lavenderSurface,
                    side: const BorderSide(color: AppColors.lavenderBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Trip Details',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VerticalDashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC4B5FD)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const dashHeight = 3.5;
    const gap = 3.0;
    double y = 2.0;
    final x = size.width / 2;
    while (y < size.height - 2) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + dashHeight).clamp(0, size.height - 1)),
        paint,
      );
      y += dashHeight + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
