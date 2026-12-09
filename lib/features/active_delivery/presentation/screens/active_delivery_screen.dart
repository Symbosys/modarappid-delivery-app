import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/uploaded_photo_preview.dart';
import '../../../auth/presentation/providers/rider_auth_provider.dart';
import '../../../dashboard/data/models/delivery_order_models.dart';
import '../../../dashboard/presentation/providers/delivery_dashboard_provider.dart';
import '../../../earnings/presentation/providers/delivery_earnings_provider.dart';
import '../../../orders/presentation/providers/delivery_orders_provider.dart';
import '../widgets/delivery_route_map_card.dart';

/// Step-by-step live order execution screen from Store Pickup to Customer Drop.
class ActiveDeliveryScreen extends ConsumerStatefulWidget {
  const ActiveDeliveryScreen({
    super.key,
    required this.orderId,
  });

  final String orderId;

  @override
  ConsumerState<ActiveDeliveryScreen> createState() =>
      _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends ConsumerState<ActiveDeliveryScreen> {
  final Set<int> _checkedItems = <int>{};
  final TextEditingController _pickupOtpController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _cashCollected = false;
  String _pickupPhotoName = '';
  String _proofPhotoName = '';
  Uint8List? _pickupPhotoBytes;
  Uint8List? _proofPhotoBytes;
  String? _lastPingLabel;

  @override
  void dispose() {
    _pickupOtpController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  int _stepIndex(DeliveryOrderStage stage) {
    switch (stage) {
      case DeliveryOrderStage.readyForPickup:
      case DeliveryOrderStage.partnerAssigned:
        return 0;
      case DeliveryOrderStage.pickedUp:
        return 1;
      case DeliveryOrderStage.outForDelivery:
        return 2;
      case DeliveryOrderStage.delivered:
      case DeliveryOrderStage.cancelled:
        return 3;
    }
  }

  Future<void> _capturePhoto(
    String label,
    String orderId,
    void Function(Uint8List? bytes, String path) onPicked,
  ) async {
    final fallbackName = '${label.toLowerCase().replaceAll(' ', '_')}.jpg';
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isNotEmpty) {
        onPicked(bytes, '');
      }
      final uploaded = await ref.read(riderAuthProvider.notifier).uploadPickedFile(
            file,
            fallbackName: fallbackName,
            folder: 'proof',
            field: 'proof',
            orderId: orderId,
          );
      if (mounted) {
        onPicked(bytes.isNotEmpty ? bytes : null, uploaded);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('$label photo uploaded successfully'),
              backgroundColor: AppColors.online,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        onPicked(null, fallbackName);
      }
    }
  }

  Future<void> _emitLocationPing(DeliveryOrderTask order) async {
    double lat = order.storeLatitude;
    double lng = order.storeLongitude;
    try {
      final pos =
          await ref.read(locationTrackingServiceProvider).getCurrentPosition();
      if (pos != null) {
        lat = pos.latitude;
        lng = pos.longitude;
      }
    } catch (_) {}

    try {
      ref.read(socketTrackingServiceProvider).emitPartnerLocation(
            orderId: order.orderId,
            latitude: lat,
            longitude: lng,
          );
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _lastPingLabel =
          'Live GPS synced (${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)})';
    });
  }

  void _showStageError(String fallbackMessage) {
    final msg = ref.read(deliveryOrdersProvider).errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text((msg != null && msg.isNotEmpty) ? msg : fallbackMessage),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onArrivedAtStore(DeliveryOrderTask order) async {
    final pickupOtp = _pickupOtpController.text.trim();
    if (pickupOtp.length != 4) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Enter the 4-digit Pickup OTP from vendor'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final updated =
        await ref.read(deliveryOrdersProvider.notifier).advanceOrderStage(
              order: order,
              nextStage: DeliveryOrderStage.pickedUp,
              otp: pickupOtp,
            );
    if (!mounted) return;
    if (updated == null) {
      _showStageError('Invalid vendor pickup OTP');
    }
  }

  Future<void> _onStartOutForDelivery(DeliveryOrderTask order) async {
    if (order.items.isNotEmpty && _checkedItems.length < order.items.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please verify all order items before leaving store'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await _emitLocationPing(order);
    if (!mounted) return;
    final updated =
        await ref.read(deliveryOrdersProvider.notifier).advanceOrderStage(
              order: order,
              nextStage: DeliveryOrderStage.outForDelivery,
              proofPhotoPath: _pickupPhotoName,
            );
    if (!mounted) return;
    if (updated == null) {
      _showStageError('Failed to start delivery');
    }
  }

  Future<void> _onCompleteDelivery(DeliveryOrderTask order) async {
    final isCod = order.paymentMethod == DeliveryPaymentMethod.cod;
    if (isCod && !_cashCollected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Confirm COD cash collection of ₹${order.orderTotal.round()} first',
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final enteredOtp = _otpController.text.trim();
    final hasLocalDemoOtp = order.deliveryOtp.trim().isNotEmpty;
    if (enteredOtp.length != 4 ||
        (hasLocalDemoOtp && enteredOtp != order.deliveryOtp.trim())) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              hasLocalDemoOtp
                  ? 'Enter the 4-digit customer OTP (${order.deliveryOtp})'
                  : 'Enter the 4-digit customer Delivery OTP',
            ),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final completed =
        await ref.read(deliveryOrdersProvider.notifier).advanceOrderStage(
              order: order,
              nextStage: DeliveryOrderStage.delivered,
              otp: enteredOtp,
              proofPhotoPath: _proofPhotoName,
            );
    if (!mounted) return;
    if (completed == null) {
      _showStageError('Failed to complete delivery');
      return;
    }

    ref.read(deliveryEarningsProvider.notifier).creditDeliveryEarning(
          orderNumber: order.orderNumber,
          amount: order.totalTripPayout,
          subtitle:
              'Base ₹${order.riderEarning.round()}${order.surgeBonus > 0 ? ' + Surge ₹${order.surgeBonus.round()}' : ''} • ${order.paymentMethod.label}',
        );

    await _showDeliveryCompletedDialog(order);
    if (mounted) {
      context.go(RoutePaths.dashboard);
    }
  }

  Future<void> _showDeliveryCompletedDialog(DeliveryOrderTask order) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.onlineSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.online,
                size: 38,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Delivery Completed!',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Order #${order.orderNumber} delivered cleanly. ₹${order.totalTripPayout.round()} added to your wallet.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Back to Duty Home'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeOrder = ref.watch(deliveryDashboardProvider).activeOrder;
    final order = (activeOrder != null && activeOrder.orderId == widget.orderId)
        ? activeOrder
        : ref.read(deliveryOrdersProvider.notifier).findById(widget.orderId);
    final isUpdating = ref.watch(deliveryOrdersProvider).isUpdatingStatus;

    if (order == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const ModaBrandHeader(
              title: 'Active Delivery',
              showBackButton: true,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: DeliveryStateCard(
                icon: Icons.delivery_dining_outlined,
                title: 'No Active Delivery',
                message: 'Order #${widget.orderId} is not currently active.',
                actionLabel: 'Go to Duty Home',
                onAction: () => context.go(RoutePaths.dashboard),
              ),
            ),
          ],
        ),
      );
    }

    final stepIdx = _stepIndex(order.stage);
    final isDropPhase = stepIdx >= 2;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ModaBrandHeader(
            title: 'Active Delivery',
            subtitle: '#${order.orderNumber} • Est. ₹${order.totalTripPayout.round()}',
            showBackButton: true,
            trailing: order.paymentMethod == DeliveryPaymentMethod.cod
                ? DeliveryStatusBadge.cod(
                    label: 'COD ₹${order.orderTotal.round()}',
                  )
                : DeliveryStatusBadge.online(label: 'Prepaid'),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProgressStepper(stepIdx),
                  const SizedBox(height: 14),
                  _buildTargetContactAndMapCard(order, isDropPhase: isDropPhase),
                  const SizedBox(height: 14),
                  if (stepIdx == 0) _buildPickupActionSection(order, isUpdating),
                  if (stepIdx == 1) _buildVerifyItemsSection(order, isUpdating),
                  if (stepIdx == 2)
                    _buildOutForDeliverySection(order, isUpdating),
                  if (stepIdx == 3)
                    DeliveryStateCard(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Trip ${order.stage.label}',
                      message:
                          'Trip payout of ₹${order.totalTripPayout.round()} recorded.',
                      actionLabel: 'Back to Home',
                      onAction: () => context.go(RoutePaths.dashboard),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStepper(int currentStep) {
    const labels = <String>[
      'Head to Store',
      'Pick Up',
      'Out for Drop',
      'Delivered',
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lavenderBorder),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final isDone = index <= currentStep;
          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    if (index > 0)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: isDone
                              ? AppColors.primary
                              : AppColors.lavenderBorder,
                        ),
                      ),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isDone ? AppColors.primary : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDone
                              ? AppColors.primary
                              : AppColors.lavenderBorder,
                        ),
                      ),
                      child: Center(
                        child: isDone
                            ? const Icon(Icons.check_rounded,
                                size: 14, color: Colors.white)
                            : Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                ),
                              ),
                      ),
                    ),
                    if (index < labels.length - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: index < currentStep
                              ? AppColors.primary
                              : AppColors.lavenderBorder,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    labels[index],
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10.5,
                      fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
                      color: isDone ? AppColors.primary : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTargetContactAndMapCard(
    DeliveryOrderTask order, {
    required bool isDropPhase,
  }) {
    final targetName = isDropPhase ? order.customerName : order.storeName;
    final targetAddress = isDropPhase
        ? '${order.dropAddress}, ${order.dropArea}, ${order.dropCity} ${order.dropPincode}'
        : order.storeAddress;
    final targetPhone = isDropPhase ? order.customerPhone : order.storePhone;
    final targetLat = isDropPhase ? order.dropLatitude : order.storeLatitude;
    final targetLng = isDropPhase ? order.dropLongitude : order.storeLongitude;
    final distanceKm =
        isDropPhase ? order.dropDistanceKm : order.pickupDistanceKm;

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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDropPhase
                      ? AppColors.onlineSurface
                      : AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isDropPhase
                      ? Icons.person_pin_circle_outlined
                      : Icons.storefront_outlined,
                  color: isDropPhase ? AppColors.online : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDropPhase ? 'DROP LOCATION' : 'PICKUP STORE',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color:
                            isDropPhase ? AppColors.online : AppColors.primary,
                      ),
                    ),
                    Text(
                      targetName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${distanceKm.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            targetAddress,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          DeliveryRouteMapCard(
            storeName: order.storeName,
            dropArea: order.dropArea,
            distanceKm: distanceKm,
            estimatedMinutes: order.estimatedMinutes,
            isDropPhase: isDropPhase,
            targetLatitude: targetLat,
            targetLongitude: targetLng,
            lastPingLabel: _lastPingLabel,
            onOpenMaps: () => ref
                .read(locationTrackingServiceProvider)
                .openMapsNavigation(
                  latitude: targetLat,
                  longitude: targetLng,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref
                      .read(locationTrackingServiceProvider)
                      .openMapsNavigation(
                        latitude: targetLat,
                        longitude: targetLng,
                      ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  icon: const Icon(Icons.navigation_outlined, size: 17),
                  label: const Text('Navigate'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => ref
                      .read(locationTrackingServiceProvider)
                      .dialPhone(targetPhone),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 17),
                  label: Text(isDropPhase ? 'Call Customer' : 'Call Store'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPickupActionSection(DeliveryOrderTask order, bool isUpdating) {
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
          const Text(
            'Verify Store Pickup OTP',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Reach ${order.storeName}, ask for the 4-digit Pickup OTP to collect ${order.totalItemCount} item(s).',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12.5,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _pickupOtpController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: const InputDecoration(
              hintText: 'Enter 4-digit vendor pickup OTP',
              prefixIcon: Icon(
                Icons.pin_outlined,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: isUpdating ? null : () => _onArrivedAtStore(order),
            icon: const Icon(Icons.store_mall_directory_outlined, size: 19),
            label: const Text('Arrived at Store'),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyItemsSection(DeliveryOrderTask order, bool isUpdating) {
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
          const Text(
            'Verify Order Items',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Check each fashion item label before starting your drop trip.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < order.items.length; i++)
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
                value: _checkedItems.contains(i),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) {
                      _checkedItems.add(i);
                    } else {
                      _checkedItems.remove(i);
                    }
                  });
                },
                title: Text(
                  order.items[i].productName,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Size: ${order.items[i].size} • Color: ${order.items[i].color} • Qty: ${order.items[i].quantity}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _capturePhoto(
              'Pickup',
              order.orderId,
              (bytes, path) => setState(() {
                if (bytes != null) _pickupPhotoBytes = bytes;
                if (path.isNotEmpty) _pickupPhotoName = path;
              }),
            ),
            icon: (_pickupPhotoBytes != null || _pickupPhotoName.isNotEmpty)
                ? UploadedPhotoThumbnail(
                    bytes: _pickupPhotoBytes,
                    imagePath: _pickupPhotoName,
                    width: 24,
                    height: 24,
                    borderRadius: 5,
                    fallback: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                    ),
                  )
                : const Icon(Icons.camera_alt_outlined, size: 18),
            label: Text(
              (_pickupPhotoName.isNotEmpty || _pickupPhotoBytes != null)
                  ? 'Pickup Photo: ${formatUploadedFileName(_pickupPhotoName, fallbackLabel: 'Attached')}'
                  : 'Capture Pickup Photo (Optional)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed:
                isUpdating ? null : () => _onStartOutForDelivery(order),
            icon: const Icon(Icons.delivery_dining_rounded, size: 19),
            label: const Text('Start Out for Delivery'),
          ),
        ],
      ),
    );
  }

  Widget _buildOutForDeliverySection(DeliveryOrderTask order, bool isUpdating) {
    final isCod = order.paymentMethod == DeliveryPaymentMethod.cod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isCod) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payments_rounded,
                        color: AppColors.warning, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Collect Cash: ₹${order.orderTotal.round()}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Material(
                  type: MaterialType.transparency,
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.online,
                    value: _cashCollected,
                    onChanged: (v) =>
                        setState(() => _cashCollected = v ?? false),
                    title: Text(
                      'I have collected ₹${order.orderTotal.round()} cash from customer',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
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
                  const Expanded(
                    child: Text(
                      'Customer Delivery Verification',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _emitLocationPing(order),
                    child: const Text(
                      'Sync GPS',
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
              Text(
                order.deliveryOtp.trim().isNotEmpty
                    ? 'Ask ${order.customerName} for 4-digit Delivery OTP (Demo OTP: ${order.deliveryOtp})'
                    : 'Ask ${order.customerName} for their 4-digit Delivery OTP',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  hintText: 'Enter 4-digit delivery OTP',
                  prefixIcon: Icon(
                    Icons.pin_outlined,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _capturePhoto(
                  'Delivery Proof',
                  order.orderId,
                  (bytes, path) => setState(() {
                    if (bytes != null) _proofPhotoBytes = bytes;
                    if (path.isNotEmpty) _proofPhotoName = path;
                  }),
                ),
                icon: (_proofPhotoBytes != null || _proofPhotoName.isNotEmpty)
                    ? UploadedPhotoThumbnail(
                        bytes: _proofPhotoBytes,
                        imagePath: _proofPhotoName,
                        width: 24,
                        height: 24,
                        borderRadius: 5,
                        fallback: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                      )
                    : const Icon(Icons.photo_camera_outlined, size: 18),
                label: Text(
                  (_proofPhotoName.isNotEmpty || _proofPhotoBytes != null)
                      ? 'Proof Attached: ${formatUploadedFileName(_proofPhotoName, fallbackLabel: 'Attached')}'
                      : 'Capture Proof of Delivery (Optional)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: isUpdating ? null : () => _onCompleteDelivery(order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.online,
                ),
                icon: isUpdating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.task_alt_rounded, size: 19),
                label: const Text('Complete Delivery'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
