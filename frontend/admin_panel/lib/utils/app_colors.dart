import 'package:flutter/material.dart';

/// "Monolithic Minimalist & Slate" palette, shared with the mobile app:
/// Royal Blue #1D4ED8, Slate Black #111827, Cool Gray #F1F5F9,
/// Emerald #059669 and White. Change the values here to re-colour the
/// whole admin panel.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Deep blue for headings, the "Care" wordmark and dark gradients.
  static const Color navy = Color(0xFF1E3A8A);

  /// Fresh teal. Main action colour (Material primary).
  static const Color primary = Color(0xFF1D4ED8);
  static const Color primaryDark = Color(0xFF1E40AF);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color tonal = Color(0xFFDBEAFE);
  static const Color tonalBorder = Color(0xFFBFDBFE);

  /// Lighter teal (Material secondary).
  static const Color secondary = Color(0xFF3B82F6);
  static const Color secondaryDark = Color(0xFF1E40AF);
  static const Color secondaryContainer = Color(0xFFDBEAFE);

  /// Orange of the caring hand (Material tertiary). Use for highlights only;
  /// use [accentDark] when the orange carries text.
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentDark = Color(0xFFB45309);
  static const Color accentContainer = Color(0xFFFEF3C7);

  // ---------------------------------------------------------------------------
  // Surfaces and text
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFF1F5F9);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);

  /// Deep teal sidebar.
  static const Color sidebar = Color(0xFF111827);
  static const Color sidebarHover = Color(0xFF1F2937);
  static const Color sidebarText = Color(0xFFE5E7EB);
  static const Color sidebarMuted = Color(0xFF9CA3AF);

  static const Color text = Color(0xFF111827);
  static const Color textMuted = Color(0xFF4B5563);
  static const Color textSubtle = Color(0xFF6B7280);

  // ---------------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------------

  static const Color success = Color(0xFF059669);
  static const Color warning = accentDark;
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color info = secondaryDark;
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color infoBg = secondaryContainer;
  static const Color neutral = Color(0xFF64748B);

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
    BoxShadow(color: Color(0x0A1E3A8A), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D1E3A8A), blurRadius: 14, offset: Offset(0, 5)),
  ];

  /// Teal glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x331D4ED8), blurRadius: 20, offset: Offset(0, 8)),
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
