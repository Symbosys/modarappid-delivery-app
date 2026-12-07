import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../../data/models/delivery_order_models.dart';
import '../providers/delivery_dashboard_provider.dart';
import '../widgets/incoming_order_card.dart';

/// Live Rider Duty Dashboard with Online/Offline switch, KPIs, Incoming Request & Pickup Queue.
///
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(deliveryDashboardProvider.notifier).loadDashboard();
      }
    });
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'RP';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _acceptAndOpen(DeliveryOrderTask order) async {
    final accepted = await ref
        .read(deliveryDashboardProvider.notifier)
        .acceptOrder(order);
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

  @override
  Widget build(BuildContext context) {
    final dashState = ref.watch(deliveryDashboardProvider);
    final profile = ref.watch(riderAuthProvider).profile;

    final riderName = profile?.name.trim().isNotEmpty == true
        ? profile!.name.trim()
        : 'Md. Saif';
    final cityZone = profile?.cityZone.trim().isNotEmpty == true
        ? profile!.cityZone.trim()
        : 'Ranchi Zone';
    final vehicleLine = profile != null && profile.vehicleNumber.isNotEmpty
        ? '${profile.vehicleType.label} • ${profile.vehicleNumber}'
        : 'Bike • JH01AB1234';
    final rating = (profile?.rating ?? 4.8).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ModaBrandHeader(
            title: 'Rider Duty Home',
            subtitle: '$cityZone • $vehicleLine',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dashState.isOnline
                    ? DeliveryStatusBadge.online()
                    : DeliveryStatusBadge.offline(),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => context.push(RoutePaths.notifications),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.lavenderSurface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.lavenderBorder),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () =>
                  ref.read(deliveryDashboardProvider.notifier).loadDashboard(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDutyCard(
                      riderName: riderName,
                      rating: rating,
                      dashState: dashState,
                    ),
                    const SizedBox(height: 14),
                    if (!dashState.isOnline) ...[
                      _buildOfflineBanner(),
                      const SizedBox(height: 14),
                    ],
                    if (dashState.activeOrder != null) ...[
                      _buildActiveTripCard(dashState.activeOrder!),
                      const SizedBox(height: 14),
                    ],
                    if (dashState.isOnline &&
                        dashState.incomingRequest != null) ...[
                      IncomingOrderCard(
                        order: dashState.incomingRequest!,
                        secondsRemaining: dashState.requestSecondsRemaining,
                        isBusy: dashState.isLoading,
                        onAccept: () =>
                            _acceptAndOpen(dashState.incomingRequest!),
                        onReject: () => ref
                            .read(deliveryDashboardProvider.notifier)
                            .rejectIncomingRequest(
                              dashState.incomingRequest!.orderId,
                            ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const Text(
                      "Today's Performance",
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildKpiGrid(dashState),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Ready for Pickup Nearby',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (dashState.isOnline &&
                            dashState.incomingRequest == null &&
                            dashState.activeOrder == null)
                          TextButton.icon(
                            onPressed: () => ref
                                .read(deliveryDashboardProvider.notifier)
                                .triggerIncomingRequest(),
                            icon: const Icon(
                              Icons.notifications_active_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Ping Order',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (dashState.availableOrders.isEmpty)
                      const DeliveryStateCard(
                        icon: Icons.inventory_2_outlined,
                        title: 'No Nearby Pickups Right Now',
                        message:
                            'Pull down to refresh or stay Online to catch incoming 30-min store pickups.',
                      )
                    else
                      for (
                        int i = 0;
                        i < dashState.availableOrders.length;
                        i++
                      ) ...[
                        _buildAvailableOrderCard(
                          dashState.availableOrders[i],
                          isOnline: dashState.isOnline,
                        ),
                        if (i < dashState.availableOrders.length - 1)
                          const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDutyCard({
    required String riderName,
    required String rating,
    required DeliveryDashboardState dashState,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lavenderBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _initials(riderName),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $riderName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.warning,
                          size: 16,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '$rating • Verified Partner',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: dashState.isOnline,
                activeTrackColor: AppColors.online,
                onChanged: dashState.isSyncingDuty
                    ? null
                    : (val) => ref
                          .read(deliveryDashboardProvider.notifier)
                          .toggleDutyStatus(val),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.lavenderBorder),
            ),
            child: Row(
              children: [
                Icon(
                  dashState.isOnline
                      ? Icons.gps_fixed_rounded
                      : Icons.gps_not_fixed_rounded,
                  size: 16,
                  color: dashState.isOnline
                      ? AppColors.online
                      : AppColors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dashState.gpsStatusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  dashState.isOnline ? 'Receiving Orders' : 'Duty Paused',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: dashState.isOnline
                        ? AppColors.online
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.power_settings_new_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "You're Currently Offline",
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Go Online to start receiving 30-min fashion deliveries.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => ref
                .read(deliveryDashboardProvider.notifier)
                .toggleDutyStatus(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(86, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: AppColors.online,
            ),
            child: const Text(
              'Go Online',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTripCard(DeliveryOrderTask order) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.delivery_dining_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Active Trip • #${order.orderNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              DeliveryStatusBadge(
                label: order.stage.label,
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${order.storeName} → ${order.dropArea}, ${order.dropCity}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => context.push(
              RoutePaths.activeDelivery.replaceAll(':orderId', order.orderId),
            ),
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
            child: const Text('Open Active Delivery'),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(DeliveryDashboardState state) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.85,
      children: [
        _KpiTile(
          icon: Icons.currency_rupee_rounded,
          label: "Today's Earnings",
          value: '₹${state.todayEarnings.round()}',
          accent: AppColors.primary,
        ),
        _KpiTile(
          icon: Icons.check_circle_outline_rounded,
          label: 'Trips Completed',
          value: '${state.tripsCompleted}',
          accent: AppColors.online,
        ),
        _KpiTile(
          icon: Icons.schedule_rounded,
          label: 'Online Hours',
          value: '${state.onlineHours.toStringAsFixed(1)} hrs',
          accent: AppColors.primaryBright,
        ),
        _KpiTile(
          icon: Icons.trending_up_rounded,
          label: 'Acceptance Rate',
          value: '${state.acceptanceRate}%',
          accent: AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildAvailableOrderCard(
    DeliveryOrderTask order, {
    required bool isOnline,
  }) {
    final isCod = order.paymentMethod == DeliveryPaymentMethod.cod;

    return Container(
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Drop: ${order.dropArea} • ${order.totalDistanceKm.toStringAsFixed(1)} km',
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
              isCod
                  ? DeliveryStatusBadge.cod(
                      label: 'COD ₹${order.orderTotal.round()}',
                    )
                  : DeliveryStatusBadge.online(label: 'Prepaid'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Payout: ₹${order.totalTripPayout.round()} • ~${order.estimatedMinutes} min',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(
                width: 112,
                height: 38,
                child: ElevatedButton(
                  onPressed: () {
                    if (!isOnline) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please go Online first to accept orders',
                          ),
                          backgroundColor: AppColors.warning,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }
                    _acceptAndOpen(order);
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    backgroundColor: isOnline
                        ? AppColors.primary
                        : AppColors.textHint,
                  ),
                  child: const Text(
                    'Accept',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
