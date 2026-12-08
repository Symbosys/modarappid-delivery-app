import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Custom-painted purple leather wallet with golden rupee coins and sparkle ticks
/// for the Total Earnings hero card.
class EarningsWalletIllustration extends StatelessWidget {
  const EarningsWalletIllustration({
    super.key,
    this.width = 112,
    this.height = 92,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _WalletCoinsPainter(),
      ),
    );
  }
}

class _WalletCoinsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Three motion / sparkle ticks at top-left
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.13, h * 0.19),
      Offset(w * 0.21, h * 0.29),
      tickPaint,
    );
    canvas.drawLine(
      Offset(w * 0.05, h * 0.30),
      Offset(w * 0.16, h * 0.36),
      tickPaint,
    );
    canvas.drawLine(
      Offset(w * 0.23, h * 0.12),
      Offset(w * 0.26, h * 0.23),
      tickPaint,
    );

    // Subtle dark shadow beneath tilted wallet
    canvas.save();
    canvas.translate(w * 0.57, h * 0.62);
    canvas.rotate(-0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(2, 6),
          width: w * 0.68,
          height: h * 0.56,
        ),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF3B0764).withValues(alpha: 0.36),
    );
    canvas.restore();

    // Two golden coins peeking from wallet top slot
    void drawCoin(Offset center, double radius, double tilt) {
      final rimPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDE047), Color(0xFFF59E0B), Color(0xFFD97706)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, rimPaint);

      final innerPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFEF08A), Color(0xFFFACC15)],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.8));
      canvas.drawCircle(center, radius * 0.80, innerPaint);

      final ringPaint = Paint()
        ..color = const Color(0xFFD97706).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawCircle(center, radius * 0.80, ringPaint);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(tilt);
      final tp = TextPainter(
        text: TextSpan(
          text: '₹',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: radius * 1.05,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFD97706),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    drawCoin(Offset(w * 0.44, h * 0.30), w * 0.145, -0.18);
    drawCoin(Offset(w * 0.67, h * 0.24), w * 0.155, -0.10);

    // Tilted 3D purple wallet front
    canvas.save();
    canvas.translate(w * 0.56, h * 0.59);
    canvas.rotate(-0.10);

    final walletRect = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.68,
      height: h * 0.54,
    );

    // Back leather lip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        walletRect.translate(0, -4),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF6D28D9),
    );

    // Front rich violet leather body
    final walletPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFA855F7), Color(0xFF7E22CE), Color(0xFF581C87)],
      ).createShader(walletRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(walletRect, const Radius.circular(14)),
      walletPaint,
    );

    // Inner stitch highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        walletRect.deflate(3.5),
        const Radius.circular(11),
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Crisp white Rupee symbol embossed on wallet
    final rupeeTp = TextPainter(
      text: const TextSpan(
        text: '₹',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    rupeeTp.paint(
      canvas,
      Offset(-rupeeTp.width / 2 - 4, -rupeeTp.height / 2 + 1),
    );

    // Side strap & silver snap button
    final claspRect = Rect.fromCenter(
      center: Offset(walletRect.width * 0.42, 0),
      width: 22,
      height: 15,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(claspRect, const Radius.circular(7.5)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC084FC), Color(0xFF7E22CE)],
        ).createShader(claspRect),
    );
    canvas.drawCircle(
      Offset(walletRect.width * 0.36, 0),
      3.5,
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Interactive 7-day bar chart with Y-axis ticks, grid lines, bar value tags,
/// and gradient highlight matching ModaRappid's Earnings Overview chart.
class EarningsWeeklyBarChart extends StatelessWidget {
  const EarningsWeeklyBarChart({
    super.key,
    required this.bars,
    required this.selectedDayIndex,
    required this.onSelectDay,
  });

  final List<double> bars;
  final int selectedDayIndex;
  final ValueChanged<int> onSelectDay;

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String _formatInr(double amount) {
    final rounded = amount.round().toString();
    if (rounded.length <= 3) return rounded;
    final lastThree = rounded.substring(rounded.length - 3);
    final leading = rounded.substring(0, rounded.length - 3);
    return '$leading,$lastThree';
  }

  double _computeCeiling(List<double> values) {
    final maxBar = values.fold<double>(0, (a, b) => math.max(a, b));
    if (maxBar <= 1000) return 1000;
    if (maxBar <= 2500) return 2500;
    return ((maxBar / 500).ceil() * 500).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final safeBars = bars.isEmpty
        ? const [1240.0, 1680.0, 1420.0, 2010.0, 1760.0, 1620.0, 1810.0]
        : bars;
    final ceiling = _computeCeiling(safeBars);
    final tickCount = 6;
    final yTicks = List<double>.generate(
      tickCount,
      (i) => ceiling * (1 - i / (tickCount - 1)),
    );

    const plotHeight = 148.0;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Y-axis tick column
            SizedBox(
              width: 44,
              height: plotHeight + 18,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const SizedBox(height: 14),
                  for (final tick in yTicks)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '₹${_formatInr(tick)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Chart plot area + bars
            Expanded(
              child: SizedBox(
                height: plotHeight + 18,
                child: Stack(
                  children: [
                    // Subtle vertical divider & horizontal dashed grid lines
                    Positioned.fill(
                      top: 18,
                      child: CustomPaint(
                        painter: _ChartGridPainter(tickCount: tickCount),
                      ),
                    ),
                    // 7 bar columns
                    Positioned.fill(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(7, (i) {
                          final value = i < safeBars.length ? safeBars[i] : 0.0;
                          final ratio = (value / ceiling).clamp(0.08, 1.0);
                          final isSelected = i == selectedDayIndex;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => onSelectDay(i),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '₹${_formatInr(value)}',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 10,
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    SizedBox(
                                      height: plotHeight - 4,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: FractionallySizedBox(
                                          heightFactor: ratio,
                                          widthFactor: 0.86,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: isSelected
                                                  ? const LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Color(0xFF9333EA),
                                                        Color(0xFF7E22CE),
                                                        Color(0xFFA855F7),
                                                      ],
                                                    )
                                                  : const LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Color(0xFFC098F8),
                                                        Color(0xFFDEC9FA),
                                                      ],
                                                    ),
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                top: Radius.circular(6),
                                                bottom: Radius.circular(3),
                                              ),
                                              boxShadow: isSelected
                                                  ? [
                                                      BoxShadow(
                                                        color: AppColors.primary
                                                            .withValues(
                                                          alpha: 0.25,
                                                        ),
                                                        blurRadius: 8,
                                                        offset:
                                                            const Offset(0, 3),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Bottom day labels aligned under each bar
        Row(
          children: [
            const SizedBox(width: 52),
            Expanded(
              child: Row(
                children: List.generate(7, (i) {
                  final isSelected = i == selectedDayIndex;
                  return Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _dayLabels[i],
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChartGridPainter extends CustomPainter {
  const _ChartGridPainter({required this.tickCount});

  final int tickCount;

  @override
  void paint(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = const Color(0xFFE6E1F2)
      ..strokeWidth = 1.0;

    // Left vertical Y-axis line
    canvas.drawLine(Offset.zero, Offset(0, size.height), axisPaint);
    // Bottom baseline
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      axisPaint,
    );

    // Subtle dashed horizontal reference lines
    final dashPaint = Paint()
      ..color = const Color(0xFFEFEBF8)
      ..strokeWidth = 1.0;
    for (int i = 0; i < tickCount - 1; i++) {
      final y = size.height * (i / (tickCount - 1));
      double x = 4;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + 4).clamp(0, size.width), y),
          dashPaint,
        );
        x += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChartGridPainter oldDelegate) =>
      oldDelegate.tickCount != tickCount;
}
