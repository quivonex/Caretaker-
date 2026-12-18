import 'package:flutter/material.dart';

/// "Monolithic Minimalist & Slate" palette: Royal Blue #1D4ED8,
/// Slate Black #111827, Cool Gray #F1F5F9, Emerald #059669, White.
///
/// Every colour of the app comes from here, so the whole app can be
/// re-coloured by changing the brand values below. For example, the
/// "Sky Blue Material 3" look is: primary 0xFF1976D2, primaryDark
/// 0xFF0D47A1, primaryLight 0xFF42A5F5, tonal 0xFFE3F0FC,
/// tonalBorder 0xFFC5DDF6, background 0xFFF1F7FF.
class AppColors {
  AppColors._();

  // Brand ---------------------------------------------------------------

  /// Royal blue: buttons, links, selected states, hero banner.
  static const Color primary = Color(0xFF1D4ED8);
  static const Color primaryDark = Color(0xFF1E40AF);
  static const Color primaryLight = Color(0xFF3B82F6);

  /// Deep blue for headings on tinted surfaces.
  static const Color primaryDeep = Color(0xFF1E3A8A);
  static const Color tealDark = primaryDark;
  static const Color tealAccent = primaryLight;
  static const Color orangeAccent = Color(0xFFF59E0B);

  /// Light tint of the primary colour (chips, tiles, selected rows).
  static const Color tonal = Color(0xFFDBEAFE);
  static const Color tonalBorder = Color(0xFFBFDBFE);

  // Surfaces and text -----------------------------------------------------

  static const Color background = Color(0xFFF1F5F9);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);

  static const Color text = Color(0xFF111827);
  static const Color textMuted = Color(0xFF4B5563);
  static const Color textSubtle = Color(0xFF6B7280);

  // Status ----------------------------------------------------------------

  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2563EB);
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color neutral = Color(0xFF64748B);

  // =====================================================
  // APP BACKGROUND GRADIENT
  // =====================================================

  static const LinearGradient backgroundGradient =
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      background,
      background,
      background,
    ],
    stops: [0.0, 0.5, 1.0],
  );

  // =====================================================
  // HEADER GRADIENT
  // =====================================================

  static const LinearGradient headerGradient =
  LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primaryLight,
      primary,
      primaryDark,
    ],
  );

  /// Strip and button of the sign in screens.
  static const LinearGradient authGradient =
  LinearGradient(
    colors: [
      primary,
      primary,
    ],
  );

  /// Soft shadow below white cards.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x08000000),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 14,
      offset: Offset(0, 5),
    ),
  ];

  /// Soft blue glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(
      color: Color(0x331D4ED8),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  /// Colour of a backend status value.
  static Color status(String value) {
    switch (value) {
      case 'APPROVED':
      case 'ACTIVE':
      case 'SUCCESS':
      case 'COMPLETED':
      case 'VERIFIED':
      case 'RESOLVED':
      case 'PRESENT':
      case 'GENERATED':
      case 'EXCELLENT':
      case 'GOOD':
      case 'AVAILABLE':
      case 'READ':
      case 'PAID':
        return success;

      case 'PENDING':
      case 'REVIEWING':
      case 'REFUND_PENDING':
      case 'HALF_DAY':
      case 'AVERAGE':
      case 'MEDIUM':
      case 'HIGH':
      case 'UNREAD':
        return warning;

      case 'REJECTED':
      case 'CANCELLED':
      case 'FAILED':
      case 'ABSENT':
      case 'POOR':
      case 'URGENT':
      case 'UNAVAILABLE':
        return danger;

      case 'ASSIGNED':
      case 'ACCEPTED':
      case 'IN_PROGRESS':
      case 'OPEN':
      case 'REQUESTED':
        return info;

      default:
        return neutral;
    }
  }
}