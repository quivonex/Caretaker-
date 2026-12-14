import 'package:flutter/material.dart';

/// Simple, sober palette: one muted teal accent, neutral greys,
/// flat white surfaces.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF2F5D62);
  static const Color primaryDark = Color(0xFF1F3F43);
  static const Color tealDark = Color(0xFF3E7A73);
  static const Color tealAccent = Color(0xFF5C948C);
  static const Color orangeAccent = Color(0xFFC08A3E);
  static const Color primaryLight = tealDark;
  static const Color tonal = Color(0xFFEDF3F2);
  static const Color tonalBorder = Color(0xFFD3E0DE);

  static const Color background = Color(0xFFF6F7F9);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF3F5F7);
  static const Color border = Color(0xFFE4E7EB);

  static const Color text = Color(0xFF1F2933);
  static const Color textMuted = Color(0xFF52606D);
  static const Color textSubtle = Color(0xFF7B8794);

  static const Color success = Color(0xFF2F855A);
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
      Color(0xFFF6F7F9),
      Color(0xFFF6F7F9),
      Color(0xFFF6F7F9),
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
      primary,
      primary,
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

  /// Brand-colored glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(
      color: Color(0x00000000),
      blurRadius: 0,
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
        return info;

      default:
        return neutral;
    }
  }
}