import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../../../core/widgets/moda_speed_bag_mark.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/uploaded_photo_preview.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../../../notifications/presentation/providers/delivery_notifications_provider.dart';
import '../../data/models/delivery_order_models.dart';
import '../providers/delivery_dashboard_provider.dart';
import '../widgets/dashboard_promo_banner.dart';
import '../widgets/incoming_order_card.dart';

/// Live Rider Duty Dashboard matching ModaRappid's modern lavender/white UI.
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
        ref.read(deliveryNotificationsProvider.notifier).loadNotifications();
      }
    });
  }

  String _firstName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Saif';
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.first;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'MS';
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

  void _onOrderActionPressed(
    DeliveryOrderTask order, {
    required bool isOnline,
  }) {
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please go Online first to accept orders'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _acceptAndOpen(order);
  }

  void _onStartDelivering(DeliveryDashboardState state) {
    if (state.activeOrder != null) {
      context.push(
        RoutePaths.activeDelivery
            .replaceAll(':orderId', state.activeOrder!.orderId),
      );
      return;
    }
    if (!state.isOnline) {
      ref.read(deliveryDashboardProvider.notifier).toggleDutyStatus(true);
      return;
    }
    if (state.incomingRequest != null) {
      _acceptAndOpen(state.incomingRequest!);
      return;
    }
    if (state.availableOrders.isNotEmpty) {
      _acceptAndOpen(state.availableOrders.first);
      return;
    }
    ref.read(deliveryDashboardProvider.notifier).triggerIncomingRequest();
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
                leading: const Icon(Icons.assignment_outlined,
                    color: AppColors.primary),
                title: const Text('Today\'s Trips'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.go(RoutePaths.orders);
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
    final profile = ref.watch(riderAuthProvider).profile;
    final unreadCount = ref
        .watch(deliveryNotificationsProvider)
        .where((n) => !n.isRead)
        .length;

    final fullName =
        profile?.name.trim().isNotEmpty == true ? profile!.name.trim() : 'Saif';
    final firstName = _firstName(fullName);
    final totalOrdersCount =
        dashState.tripsCompleted + dashState.availableOrders.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopHeader(
              riderInitials: _initials(fullName),
              avatarUrl: profile?.avatar ?? '',
              unreadCount: unreadCount,
              dashState: dashState,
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
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGreetingAndDutyRow(
                        firstName: firstName,
                        dashState: dashState,
                      ),
                      const SizedBox(height: 14),
                      _buildStatsStrip(
                        totalOrdersCount: totalOrdersCount,
                        deliveredCount: dashState.tripsCompleted,
                        todayEarnings: dashState.todayEarnings,
                      ),
                      const SizedBox(height: 14),
                      DashboardPromoBanner(
                        onStartDelivering: () => _onStartDelivering(dashState),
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
                        'Quick Actions',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildQuickActionsRow(dashState),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              "Today's Orders (${dashState.availableOrders.length})",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => context.go(RoutePaths.orders),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View All',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (dashState.availableOrders.isEmpty)
                        const DeliveryStateCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'No Nearby Pickups Right Now',
                          message:
                              'Pull down to refresh or stay Online to catch incoming 30-min store pickups.',
                        )
                      else
                        for (int i = 0;
                            i < dashState.availableOrders.length;
                            i++) ...[
                          _buildOrderTimelineCard(
                            dashState.availableOrders[i],
                            isOnline: dashState.isOnline,
                          ),
                          if (i < dashState.availableOrders.length - 1)
                            const SizedBox(height: 12),
                        ],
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
    required String riderInitials,
    required String avatarUrl,
    required int unreadCount,
    required DeliveryDashboardState dashState,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      color: AppColors.background,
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
                child: ModaCompactPartnerBrand(),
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
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => context.go(RoutePaths.profile),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFECE2FE),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFD6C4FA),
                  width: 1.4,
                ),
              ),
              alignment: Alignment.center,
              child: UploadedPhotoThumbnail(
                imagePath: avatarUrl,
                width: 38,
                height: 38,
                isCircular: true,
                fallback: Center(
                  child: Text(
                    riderInitials,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingAndDutyRow({
    required String firstName,
    required DeliveryDashboardState dashState,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good Morning, $firstName 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dashState.isOnline
                    ? "You're Online and Ready to Deliver"
                    : "You're Currently Offline",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _DutyPillToggle(
          isOnline: dashState.isOnline,
          isSyncing: dashState.isSyncingDuty,
          onTap: () => ref
              .read(deliveryDashboardProvider.notifier)
              .toggleDutyStatus(!dashState.isOnline),
        ),
      ],
    );
  }

  Widget _buildStatsStrip({
    required int totalOrdersCount,
    required int deliveredCount,
    required double todayEarnings,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EEFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9DFF9)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatStripCell(
              icon: Icons.inventory_2_outlined,
              value: '$totalOrdersCount',
              label: "Today's Orders",
            ),
          ),
          Container(width: 1, height: 34, color: const Color(0xFFDED2F5)),
          Expanded(
            child: _StatStripCell(
              icon: Icons.local_shipping_outlined,
              value: '$deliveredCount',
              label: 'Delivered',
            ),
          ),
          Container(width: 1, height: 34, color: const Color(0xFFDED2F5)),
          Expanded(
            child: _StatStripCell(
              icon: Icons.account_balance_wallet_outlined,
              value: '₹${todayEarnings.round()}',
              label: "Today's Earnings",
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.power_settings_new_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Tap Go Online to receive 30-min store pickups.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: () => ref
                  .read(deliveryDashboardProvider.notifier)
                  .toggleDutyStatus(true),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(86, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Go Online', style: TextStyle(fontSize: 12)),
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

  Widget _buildQuickActionsRow(DeliveryDashboardState state) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionCard(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Scan Order',
            onTap: () {
              if (!state.isOnline) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Go Online first to scan pickup orders'),
                    backgroundColor: AppColors.warning,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              ref
                  .read(deliveryDashboardProvider.notifier)
                  .triggerIncomingRequest();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.location_on_outlined,
            label: 'Navigate',
            onTap: () {
              final target = state.activeOrder ??
                  (state.availableOrders.isNotEmpty
                      ? state.availableOrders.first
                      : null);
              if (target == null) return;
              ref.read(locationTrackingServiceProvider).openMapsNavigation(
                    latitude: target.storeLatitude,
                    longitude: target.storeLongitude,
                  );
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.account_balance_wallet_outlined,
            label: 'My Earnings',
            onTap: () => context.go(RoutePaths.earnings),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.headset_mic_outlined,
            label: 'Support',
            onTap: () => context.push(RoutePaths.support),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderTimelineCard(
    DeliveryOrderTask order, {
    required bool isOnline,
  }) {
    final firstItemName = order.items.isNotEmpty
        ? order.items.first.productName
        : 'Fashion Apparel Order';
    final countLabel = order.totalItemCount == 1 ? 'Item' : 'Items';
    final pickupMins = (order.estimatedMinutes * 0.25).round().clamp(3, 12);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7E1F2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3ECFF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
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
                      'Order #${order.orderNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$firstItemName • ${order.totalItemCount} $countLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Pickup Pending',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 3),
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary,
                              width: 3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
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
                                '${order.pickupDistanceKm.toStringAsFixed(1)} km • $pickupMins mins',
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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 5, top: 2, bottom: 2),
                        child: SizedBox(
                          width: 2,
                          height: 14,
                          child: CustomPaint(
                            painter: _TinyDashedLinePainter(),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: Color(0xFF22C55E),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Deliver: ${order.dropArea}, ${order.dropCity}',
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
                                '${order.dropDistanceKm.toStringAsFixed(1)} km • ${order.estimatedMinutes} mins',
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
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF9333EA), Color(0xFF6D28D9)],
                  ),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _onOrderActionPressed(
                      order,
                      isOnline: isOnline,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.near_me_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Navigate',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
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

class _HeaderIconCircle extends StatelessWidget {
  const _HeaderIconCircle({
    required this.child,
    required this.onTap,
  });

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(
        side: BorderSide(color: Color(0xFFEAE5F5), width: 1.1),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DutyPillToggle extends StatelessWidget {
  const _DutyPillToggle({
    required this.isOnline,
    required this.isSyncing,
    required this.onTap,
  });

  final bool isOnline;
  final bool isSyncing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = isOnline ? const Color(0xFF22C55E) : const Color(0xFF9CA3AF);

    return GestureDetector(
      onTap: isSyncing ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 96,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: isOnline
              ? [
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Online',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ]
              : [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Offline',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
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

class _StatStripCell extends StatelessWidget {
  const _StatStripCell({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF5F0FF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAE1FA)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary, size: 25),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TinyDashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFBBA8EC)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    double y = 0;
    while (y < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + 3).clamp(0.0, size.height)),
        paint,
      );
      y += 6;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
