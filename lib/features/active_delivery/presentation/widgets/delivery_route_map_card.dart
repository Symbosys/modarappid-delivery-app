import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Stylized ModaRappid live route preview card linking Store pickup and Customer drop.
///
/// Renders safely across Web, Android, and headless widget tests without
/// blocking on native map platform channels while delegating turn-by-turn
/// directions cleanly via [onOpenMaps].
class DeliveryRouteMapCard extends StatelessWidget {
  const DeliveryRouteMapCard({
    super.key,
    required this.storeName,
    required this.dropArea,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.isDropPhase,
    required this.targetLatitude,
    required this.targetLongitude,
    this.lastPingLabel,
    this.onOpenMaps,
  });

  final String storeName;
  final String dropArea;
  final double distanceKm;
  final int estimatedMinutes;
  final bool isDropPhase;
  final double targetLatitude;
  final double targetLongitude;
  final String? lastPingLabel;
  final VoidCallback? onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final coordLabel = lastPingLabel ??
        'GPS Lock (${targetLatitude.toStringAsFixed(3)}, ${targetLongitude.toStringAsFixed(3)})';

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onOpenMaps,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF8F5FF), Color(0xFFF1EBFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lavenderBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDropPhase
                        ? AppColors.onlineSurface
                        : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDropPhase
                          ? AppColors.online.withValues(alpha: 0.4)
                          : AppColors.lavenderBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.my_location_rounded,
                        size: 12,
                        color:
                            isDropPhase ? AppColors.online : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isDropPhase ? 'DROP LEG' : 'PICKUP LEG',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDropPhase
                              ? AppColors.online
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${distanceKm.toStringAsFixed(1)} km • ~$estimatedMinutes min',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.storefront_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.east_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ),
                const Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: AppColors.online,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    dropArea,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.route_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    coordLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Open Map',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
