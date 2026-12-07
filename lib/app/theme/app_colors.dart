import 'package:flutter/material.dart';

/// Central ModaRappid Delivery Partner color palette matching the
/// ModaRappid Purple/Lavender brand system with high-contrast rider accents.
class AppColors {
  AppColors._();

  // Brand Purples & Lavenders
  static const Color primary = Color(0xFF6D28D9);
  static const Color primaryBright = Color(0xFF7C3AED);
  static const Color primaryDark = Color(0xFF5B21B6);
  static const Color lavenderSurface = Color(0xFFF3EEFF);
  static const Color lavenderTint = Color(0xFFF6F2FF);
  static const Color lavenderBorder = Color(0xFFE7DFFA);

  // Canvas, Cards & Borders
  static const Color background = Color(0xFFFFFFFF);
  static const Color subtleBackground = Color(0xFFFAF8FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEAE6F3);
  static const Color divider = Color(0xFFF1EFF7);

  // Typography
  static const Color textPrimary = Color(0xFF1A1626);
  static const Color textSecondary = Color(0xFF374151);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

  // Semantic Rider Status Colors
  static const Color online = Color(0xFF16A34A);
  static const Color onlineDark = Color(0xFF15803D);
  static const Color onlineSurface = Color(0xFFECFDF3);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSurface = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFD92D20);
  static const Color dangerSurface = Color(0xFFFEF3F2);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBright, primaryDark],
  );

  static const LinearGradient onlineGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [online, onlineDark],
  );
}
