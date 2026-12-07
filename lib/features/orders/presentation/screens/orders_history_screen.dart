import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../dashboard/data/models/delivery_order_models.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../providers/delivery_orders_provider.dart';

/// Orders / Trip History Screen with Active, Completed & Cancelled tabs.
class OrdersHistoryScreen extends ConsumerStatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  ConsumerState<OrdersHistoryScreen> createState() =>
      _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends ConsumerState<OrdersHistoryScreen> {
  int _selectedTab = 0; // 0: Active, 1: Completed, 2: Cancelled

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(deliveryOrdersProvider.notifier).loadOrders();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeOrder = ref.watch(deliveryDashboardProvider).activeOrder;
    final ordersState = ref.watch(deliveryOrdersProvider);

    final activeList = activeOrder != null
        ? <DeliveryOrderTask>[activeOrder]
        : const <DeliveryOrderTask>[];
    final completedList = ordersState.completedOrders;
    final cancelledList = ordersState.cancelledOrders;

    final currentList = _selectedTab == 0
        ? activeList
        : (_selectedTab == 1 ? completedList : cancelledList);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ModaBrandHeader(
            title: 'My Trips',
            subtitle: 'Active, completed & cancelled deliveries',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _TabSegment(
                    label: 'Active (${activeList.length})',
                    isSelected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  _TabSegment(
                    label: 'Completed (${completedList.length})',
                    isSelected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                  _TabSegment(
                    label: 'Cancelled (${cancelledList.length})',
                    isSelected: _selectedTab == 2,
                    onTap: () => setState(() => _selectedTab = 2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  ref.read(deliveryOrdersProvider.notifier).loadOrders(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  if (currentList.isEmpty)
                    DeliveryStateCard(
                      icon: Icons.inventory_2_outlined,
                      title: _selectedTab == 0
                          ? 'No Active Delivery'
                          : (_selectedTab == 1
                              ? 'No Completed Trips Yet'
                              : 'No Cancelled Trips'),
                      message: _selectedTab == 0
                          ? 'Go Online on Duty Home to accept your next 30-min order.'
                          : 'Your trip history for this category will appear here.',
                    )
                  else
                    for (int i = 0; i < currentList.length; i++) ...[
                      _TripCard(
                        order: currentList[i],
                        onTap: () {
                          final order = currentList[i];
                          if (order.stage.isActiveTrip) {
                            context.push(
                              RoutePaths.activeDelivery
                                  .replaceAll(':orderId', order.orderId),
                            );
                          } else {
                            context.push(
                              RoutePaths.tripDetails
                                  .replaceAll(':orderId', order.orderId),
                            );
                          }
                        },
                      ),
                      if (i < currentList.length - 1)
                        const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabSegment extends StatelessWidget {
  const _TabSegment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.order,
    required this.onTap,
  });

  final DeliveryOrderTask order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDelivered = order.stage == DeliveryOrderStage.delivered;
    final isCancelled = order.stage == DeliveryOrderStage.cancelled;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${order.orderNumber}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (isDelivered)
                  DeliveryStatusBadge.online(label: 'Delivered')
                else if (isCancelled)
                  DeliveryStatusBadge.offline(label: 'Cancelled')
                else
                  DeliveryStatusBadge(
                    label: order.stage.label,
                    backgroundColor: AppColors.lavenderSurface,
                    foregroundColor: AppColors.primary,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${order.storeName} → ${order.dropArea}, ${order.dropCity}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.totalDistanceKm.toStringAsFixed(1)} km • ${order.paymentMethod.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  'Payout ₹${order.totalTripPayout.round()}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
