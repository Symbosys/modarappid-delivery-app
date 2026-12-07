import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Shared ModaRappid brand mark & optional page header used across screens.
class ModaBrandHeader extends StatelessWidget {
  const ModaBrandHeader({
    super.key,
    this.title,
    this.subtitle,
    this.showBackButton = false,
    this.onBackPressed,
    this.trailing,
    this.showPartnerBadge = true,
  });

  final String? title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final Widget? trailing;
  final bool showPartnerBadge;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 20,
                      child: CustomPaint(painter: _BrandBagPainter()),
                    ),
                    const SizedBox(width: 6),
                    Text.rich(
                      const TextSpan(
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          fontStyle: FontStyle.italic,
                          letterSpacing: -0.2,
                        ),
                        children: [
                          TextSpan(
                            text: 'Moda',
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                          TextSpan(
                            text: 'Rappid',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    if (showPartnerBadge) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavenderSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.lavenderBorder),
                        ),
                        child: const Text(
                          'Delivery Partner',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (title != null || showBackButton || trailing != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (showBackButton)
                      GestureDetector(
                        onTap:
                            onBackPressed ?? () => Navigator.of(context).maybePop(),
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.only(right: 10, left: 4, top: 2, bottom: 2),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                    if (title != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (subtitle != null && subtitle!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      const Spacer(),
                    ?trailing,
                  ],
                ),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _BrandBagPainter extends CustomPainter {
  const _BrandBagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(const Offset(1, 8.5), const Offset(5.5, 8.5), strokePaint);
    canvas.drawLine(const Offset(0, 12), const Offset(5.5, 12), strokePaint);
    canvas.drawLine(const Offset(2, 15.5), const Offset(5.5, 15.5), strokePaint);

    final bagRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(8.5, 6.5, 13.5, 11.5),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(bagRect, strokePaint);

    final handlePath = Path()
      ..moveTo(12, 6.5)
      ..arcToPoint(
        const Offset(18.5, 6.5),
        radius: const Radius.circular(3.3),
      );
    canvas.drawPath(handlePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
