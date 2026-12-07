import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/moda_brand_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../dashboard/data/models/delivery_order_models.dart';
import '../providers/delivery_orders_provider.dart';

/// Detailed Trip Receipt & Payout Breakdown screen for completed/cancelled trips.
class TripDetailsScreen extends ConsumerWidget {
  const TripDetailsScreen({
    super.key,
    required this.orderId,
  });

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.read(deliveryOrdersProvider.notifier).findById(orderId);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ModaBrandHeader(
            title: 'Trip Details',
            subtitle: 'Order #$orderId',
            showBackButton: true,
          ),
          Expanded(
            child: order == null
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: DeliveryStateCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'Trip Record Unavailable',
                      message: 'Pull down on My Trips to reload trip history.',
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.lavenderSurface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.lavenderBorder),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Trip Payout',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    Text(
                                      '₹${order.totalTripPayout.round()}',
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              order.stage == DeliveryOrderStage.delivered
                                  ? DeliveryStatusBadge.online(
                                      label: 'Delivered',
                                    )
                                  : DeliveryStatusBadge.offline(
                                      label: order.stage.label,
                                    ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DetailCard(
                          title: 'Route Summary',
                          children: [
                            _InfoRow(
                              label: 'Pickup Store',
                              value: '${order.storeName}\n${order.storeAddress}',
                            ),
                            const SizedBox(height: 10),
                            _InfoRow(
                              label: 'Customer Drop',
                              value:
                                  '${order.customerName}\n${order.dropAddress}, ${order.dropArea}, ${order.dropCity}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailCard(
                          title: 'Items (${order.totalItemCount})',
                          children: [
                            for (final item in order.items)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.quantity}x ${item.productName} (${item.size}, ${item.color})',
                                        style: const TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 13,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '₹${item.unitPrice.round()}',
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DetailCard(
                          title: 'Fare Breakdown',
                          children: [
                            _PayoutLine(
                              label: 'Base Delivery Fare',
                              value: '₹${order.riderEarning.round()}',
                            ),
                            const SizedBox(height: 6),
                            _PayoutLine(
                              label: 'Express Surge Bonus',
                              value: '₹${order.surgeBonus.round()}',
                            ),
                            const SizedBox(height: 6),
                            _PayoutLine(
                              label: 'Payment Mode',
                              value: order.paymentMethod.label,
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(),
                            ),
                            _PayoutLine(
                              label: 'Total Earned',
                              value: '₹${order.totalTripPayout.round()}',
                              isBold: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _PayoutLine extends StatelessWidget {
  const _PayoutLine({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: isBold ? 14 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: isBold ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
