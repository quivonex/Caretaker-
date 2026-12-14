import 'package:flutter/material.dart';

/// CareTaker brand palette, taken from the logo:
/// navy roof & "Care" text, teal person & "Taker" text, orange caring hand.
/// Change the values here to re-colour the whole app.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  /// Navy of the "Care" wordmark.
  static const Color navy = Color(0xFF0D3B70);

  /// Blue of the logo roof. Main action colour (Material primary).
  static const Color primary = Color(0xFF0A5C9E);
  static const Color primaryDark = navy;
  static const Color primaryLight = Color(0xFF3A8BC9);
  static const Color tonal = Color(0xFFE3EFFA);
  static const Color tonalBorder = Color(0xFFC3DAEF);

  /// Teal of the "Taker" wordmark (Material secondary).
  static const Color secondary = Color(0xFF0A9EA5);
  static const Color secondaryDark = Color(0xFF00767C);
  static const Color secondaryContainer = Color(0xFFD3F1F2);

  /// Orange of the caring hand (Material tertiary). Use for highlights only;
  /// use [accentDark] when the orange carries text.
  static const Color accent = Color(0xFFF28C1A);
  static const Color accentDark = Color(0xFFB35A00);
  static const Color accentContainer = Color(0xFFFFE8CC);

  // ---------------------------------------------------------------------------
  // Surfaces and text
  // ---------------------------------------------------------------------------

  static const Color background = Color(0xFFF3F6FA);
  static const Color surface = Colors.white;
  static const Color fieldFill = Color(0xFFF7FAFC);
  static const Color border = Color(0xFFE1E8F0);

  /// Navy sidebar.
  static const Color sidebar = Color(0xFF0B2A4A);
  static const Color sidebarHover = Color(0xFF14395F);
  static const Color sidebarText = Color(0xFFD2E0EE);
  static const Color sidebarMuted = Color(0xFF8099B5);

  static const Color text = Color(0xFF0F2440);
  static const Color textMuted = Color(0xFF4D5F75);
  static const Color textSubtle = Color(0xFF8798AC);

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
  static const Color neutral = Color(0xFF5A6B80);

  // ---------------------------------------------------------------------------
  // Gradients and shadows
  // ---------------------------------------------------------------------------

  /// Navy -> blue -> teal, like the sweep of the logo.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, primary, secondaryDark],
  );

  /// Strip and button of the sign in screens.
  static const LinearGradient authGradient = LinearGradient(
    colors: [navy, primary, Color(0xFF1689A8)],
  );

  /// Orange of the caring hand.
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFA53A), accent],
  );

  /// Soft shadow below white cards.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A0D2B4F), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D0D2B4F), blurRadius: 14, offset: Offset(0, 5)),
  ];

  /// Blue glow below hero surfaces.
  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x330A5C9E), blurRadius: 20, offset: Offset(0, 8)),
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
