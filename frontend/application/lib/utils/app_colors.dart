import 'package:flutter/material.dart';

/// "CareTaker Teal & Green" palette, sampled from the three design images
/// (caretaker, customer and admin mockups): teal header and buttons
/// #0B9586 / #0D726A, emerald #0B8A52 for Check In and success, amber
/// #E59A0A / #FFEDC9 for amounts due and pending, light teal #DCEFEC chips
/// and a #EDF6F5 background with white cards.
class AppColors {
  AppColors._();

  // Brand ---------------------------------------------------------------

  /// Teal: buttons, links, selected states, hero banner.
  static const Color primary = Color(0xFF0D726A);
  static const Color primaryDark = Color(0xFF0D726A);
  static const Color primaryLight = Color(0xFF2BAE9F);

  /// Deep teal for headings on tinted surfaces.
  static const Color primaryDeep = Color(0xFF0A4F49);
  static const Color tealDark = primaryDark;
  static const Color tealAccent = primaryLight;
  static const Color orangeAccent = Color(0xFFE59A0A);

  /// Light tint of the primary colour (chips, tiles, selected rows).
  static const Color tonal = Color(0xFFDCEFEC);
  static const Color tonalBorder = Color(0xFFBFE2DD);

  // Surfaces and text -----------------------------------------------------

  static const Color background = Color(0xFFEDF6F5);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF5FAF9);
  static const Color border = Color(0xFFD9E8E5);

  static const Color text = Color(0xFF0F1A19);
  static const Color textMuted = Color(0xFF4A5B59);
  static const Color textSubtle = Color(0xFF788A87);

  // Status ----------------------------------------------------------------

  static const Color success = Color(0xFF0B8A52);
  static const Color warning = Color(0xFFB4570F);
  static const Color danger = Color(0xFFC8372D);
  static const Color dangerBg = Color(0xFFFBE4E2);
  static const Color info = Color(0xFF0E7C86);
  static const Color successBg = Color(0xFFD6F2E3);
  static const Color warningBg = Color(0xFFFFEDC9);
  static const Color neutral = Color(0xFF5F716E);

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
      color: Color(0x330B9586),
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
      case 'DUE':
      case 'NOT_PAID':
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