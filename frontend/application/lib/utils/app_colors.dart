import 'package:flutter/material.dart';

/// "Fresh Teal Healthcare" palette (design 2 of the theme showcase).
///
/// Every colour of the app comes from here, so the whole app can be
/// re-coloured by changing the brand values below. For example, the
/// "Sky Blue Material 3" look is: primary 0xFF1976D2, primaryDark
/// 0xFF0D47A1, primaryLight 0xFF42A5F5, tonal 0xFFE3F0FC,
/// tonalBorder 0xFFC5DDF6, background 0xFFF1F7FF.
class AppColors {
  AppColors._();

  // Brand ---------------------------------------------------------------

  /// Fresh teal: buttons, links, selected states, hero banner.
  static const Color primary = Color(0xFF009C95);
  static const Color primaryDark = Color(0xFF00736E);
  static const Color primaryLight = Color(0xFF2BBFB7);

  /// Deep teal for headings on tinted surfaces.
  static const Color primaryDeep = Color(0xFF0B4F4B);
  static const Color tealDark = primaryDark;
  static const Color tealAccent = primaryLight;
  static const Color orangeAccent = Color(0xFFF2A33A);

  /// Light tint of the primary colour (chips, tiles, selected rows).
  static const Color tonal = Color(0xFFDDF3F1);
  static const Color tonalBorder = Color(0xFFC4E8E5);

  // Surfaces and text -----------------------------------------------------

  static const Color background = Color(0xFFF0FAF8);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF3F8F7);
  static const Color border = Color(0xFFE0ECEA);

  static const Color text = Color(0xFF1B2B2A);
  static const Color textMuted = Color(0xFF52625F);
  static const Color textSubtle = Color(0xFF7D8D8A);

  // Status ----------------------------------------------------------------

  static const Color success = Color(0xFF2E8B57);
  static const Color warning = Color(0xFFB7791F);
  static const Color danger = Color(0xFFC53030);
  static const Color dangerBg = Color(0xFFFDECEC);
  static const Color info = Color(0xFF3B6E9E);
  static const Color successBg = Color(0xFFE8F5EE);
  static const Color warningBg = Color(0xFFFDF6E7);
  static const Color neutral = Color(0xFF616E7C);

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

  /// Soft teal glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(
      color: Color(0x33009C95),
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