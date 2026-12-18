import 'package:flutter/material.dart';

/// "Fresh Teal Healthcare" palette (design 2 of the theme showcase),
/// shared with the mobile app. Change the values here to re-colour the
/// whole admin panel. For the "Sky Blue Material 3" look use primary
/// 0xFF1976D2, navy 0xFF0D47A1, primaryLight 0xFF42A5F5,
/// tonal 0xFFE3F0FC and background 0xFFF1F7FF.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Deep teal for headings, the "Care" wordmark and dark gradients.
  static const Color navy = Color(0xFF0B4F4B);

  /// Fresh teal. Main action colour (Material primary).
  static const Color primary = Color(0xFF009C95);
  static const Color primaryDark = Color(0xFF00736E);
  static const Color primaryLight = Color(0xFF2BBFB7);
  static const Color tonal = Color(0xFFDDF3F1);
  static const Color tonalBorder = Color(0xFFC4E8E5);

  /// Lighter teal (Material secondary).
  static const Color secondary = Color(0xFF2BB3AC);
  static const Color secondaryDark = Color(0xFF00807A);
  static const Color secondaryContainer = Color(0xFFD3F1EE);

  /// Orange of the caring hand (Material tertiary). Use for highlights only;
  /// use [accentDark] when the orange carries text.
  static const Color accent = Color(0xFFF28C1A);
  static const Color accentDark = Color(0xFFB35A00);
  static const Color accentContainer = Color(0xFFFFE8CC);

  // ---------------------------------------------------------------------------
  // Surfaces and text
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFF0FAF8);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF5FBFA);
  static const Color border = Color(0xFFE0ECEA);

  /// Deep teal sidebar.
  static const Color sidebar = Color(0xFF073B38);
  static const Color sidebarHover = Color(0xFF0E4D49);
  static const Color sidebarText = Color(0xFFD2EEEB);
  static const Color sidebarMuted = Color(0xFF7FB0AB);

  static const Color text = Color(0xFF1B2B2A);
  static const Color textMuted = Color(0xFF52625F);
  static const Color textSubtle = Color(0xFF7D8D8A);

  // ---------------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF178A5B);
  static const Color warning = accentDark;
  static const Color danger = Color(0xFFC2413B);
  static const Color dangerBg = Color(0xFFFDECEB);
  static const Color info = secondaryDark;
  static const Color successBg = Color(0xFFE2F5EC);
  static const Color warningBg = Color(0xFFFFF1E0);
  static const Color infoBg = secondaryContainer;
  static const Color neutral = Color(0xFF5E6E6B);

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
    BoxShadow(color: Color(0x0A0B4F4B), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D0B4F4B), blurRadius: 14, offset: Offset(0, 5)),
  ];

  /// Teal glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x33009C95), blurRadius: 20, offset: Offset(0, 8)),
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
