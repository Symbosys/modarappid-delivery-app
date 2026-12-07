import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/providers/delivery_core_providers.dart';
import '../../../../core/widgets/moda_brand_header.dart';

/// 24/7 Rider Support, Emergency SOS Helpline & Delivery FAQs screen.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  static const List<Map<String, String>> _faqs = [
    {
      'q': 'What if the customer is unreachable at drop?',
      'a':
          'Call the customer twice via the Call Customer button, wait 5 minutes, and contact Rider Support before returning items to the store.',
    },
    {
      'q': 'Store is taking longer than 10 minutes to pack?',
      'a':
          'Tap Call Store from Active Delivery to confirm packing time, or reach out to Rider Support for dispatch reassignment.',
    },
    {
      'q': 'When are COD cash collections settled?',
      'a':
          'Collected COD amounts adjust against your partner wallet or weekly bank/UPI settlement cycle automatically.',
    },
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ModaBrandHeader(
            title: 'Rider Support & SOS',
            subtitle: '24/7 Partner Helpline & Guidelines',
            showBackButton: true,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.emergency_outlined,
                                color: AppColors.danger, size: 22),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Emergency Rider Helpline',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Need immediate help during an active delivery or road emergency? Call our 24/7 dispatch desk.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () => ref
                              .read(locationTrackingServiceProvider)
                              .dialPhone('+91 1800123456'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text('Call Rider Helpline'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Frequently Asked Questions',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final item in _faqs) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          shape: const Border(),
                          collapsedShape: const Border(),
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 14),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          title: Text(
                            item['q']!,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          children: [
                            Text(
                              item['a']!,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
