import 'package:flutter/material.dart';

/// "CareTaker Teal & Green" palette, sampled from the three design images
/// (caretaker, customer and admin mockups): teal header and buttons
/// #0B9586 / #0D726A, emerald #0B8A52 for Check In and success, amber
/// #E59A0A / #FFEDC9 for amounts due and pending, light teal #DCEFEC chips
/// and a #EDF6F5 background with white cards.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Deep teal for headings, the "Care" wordmark and dark gradients.
  static const Color navy = Color(0xFF0A4F49);

  /// Fresh teal. Main action colour (Material primary).
  static const Color primary = Color(0xFF0B9586);
  static const Color primaryDark = Color(0xFF0D726A);
  static const Color primaryLight = Color(0xFF2BAE9F);
  static const Color tonal = Color(0xFFDCEFEC);
  static const Color tonalBorder = Color(0xFFBFE2DD);

  /// Lighter teal (Material secondary).
  static const Color secondary = Color(0xFF2BAE9F);
  static const Color secondaryDark = Color(0xFF0D726A);
  static const Color secondaryContainer = Color(0xFFDCEFEC);

  /// Orange of the caring hand (Material tertiary). Use for highlights only;
  /// use [accentDark] when the orange carries text.
  static const Color accent = Color(0xFFE59A0A);
  static const Color accentDark = Color(0xFFB4570F);
  static const Color accentContainer = Color(0xFFFFEDC9);

  // ---------------------------------------------------------------------------
  // Surfaces and text
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFEDF6F5);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF5FAF9);
  static const Color border = Color(0xFFD9E8E5);

  /// Deep teal sidebar.
  static const Color sidebar = Color(0xFF0A3F3A);
  static const Color sidebarHover = Color(0xFF0F4F49);
  static const Color sidebarText = Color(0xFFDDEFEC);
  static const Color sidebarMuted = Color(0xFF8FB5B0);

  static const Color text = Color(0xFF0F1A19);
  static const Color textMuted = Color(0xFF4A5B59);
  static const Color textSubtle = Color(0xFF788A87);

  // ---------------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF0B8A52);
  static const Color warning = accentDark;
  static const Color danger = Color(0xFFC8372D);
  static const Color dangerBg = Color(0xFFFBE4E2);
  static const Color info = secondaryDark;
  static const Color successBg = Color(0xFFD6F2E3);
  static const Color warningBg = Color(0xFFFFEDC9);
  static const Color infoBg = secondaryContainer;
  static const Color neutral = Color(0xFF5F716E);

  // ---------------------------------------------------------------------------
  // Gradients and shadows
  // ---------------------------------------------------------------------------

  /// Deep teal -> fresh teal.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary, primaryLight],
  );

  /// Strip and button of the sign in screens.
  static const LinearGradient authGradient = LinearGradient(
    colors: [primaryDark, primary, primaryLight],
  );

  /// Orange of the caring hand.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFA53A), accent],
  );

  /// Soft shadow below white cards.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A0A4F49), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D0A4F49), blurRadius: 14, offset: Offset(0, 5)),
  ];

  /// Teal glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x330B9586), blurRadius: 20, offset: Offset(0, 8)),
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
