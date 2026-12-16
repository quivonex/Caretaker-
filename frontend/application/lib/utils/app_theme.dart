import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Light "Fresh Teal" theme. Text uses the platform's standard app font
/// (Roboto on Android, San Francisco on iOS); colours come from [AppColors].
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    // The platform's standard font (Roboto, San Francisco, Segoe UI...).
    final base = Typography.material2021(platform: defaultTargetPlatform)
        .black
        .bodyMedium!;
    final font = TextStyle(
        fontFamily: base.fontFamily,
        fontFamilyFallback: base.fontFamilyFallback);
    TextStyle s(double size, FontWeight weight, double height,
            {double tracking = 0, Color color = AppColors.text}) =>
        font.copyWith(
          fontSize: size,
          fontWeight: weight,
          height: height / size,
          letterSpacing: tracking * size,
          color: color,
        );

    final textTheme = TextTheme(
      displayLarge: s(32, FontWeight.w700, 40, tracking: -0.02),
      displayMedium: s(26, FontWeight.w700, 34, tracking: -0.015),
      displaySmall: s(24, FontWeight.w600, 32, tracking: -0.01),
      headlineLarge: s(28, FontWeight.w700, 34, tracking: -0.02),
      headlineMedium: s(24, FontWeight.w700, 32, tracking: -0.015),
      headlineSmall: s(22, FontWeight.w600, 28, tracking: -0.01),
      titleLarge: s(18, FontWeight.w600, 24, tracking: -0.005),
      titleMedium: s(16, FontWeight.w600, 22),
      titleSmall: s(14, FontWeight.w600, 20),
      bodyLarge: s(16, FontWeight.w400, 24),
      bodyMedium: s(14, FontWeight.w400, 20),
      bodySmall: s(12, FontWeight.w400, 16, color: AppColors.textMuted),
      labelLarge: s(14, FontWeight.w600, 20, tracking: 0.01),
      labelMedium: s(12, FontWeight.w500, 16,
          tracking: 0.02, color: AppColors.textMuted),
      labelSmall: s(11, FontWeight.w600, 14, tracking: 0.03),
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.tonal,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.tealDark,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFEFF1F1),
      onSecondaryContainer: const Color(0xFF2A3738),
      tertiary: AppColors.orangeAccent,
      onTertiary: AppColors.text,
      tertiaryContainer: const Color(0xFFF1EEE9),
      onTertiaryContainer: const Color(0xFF494033),
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textMuted,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );

    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      dividerTheme:
          const DividerThemeData(color: AppColors.border, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: const Color(0x14000000),
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: input(Colors.transparent),
        enabledBorder: input(AppColors.border),
        focusedBorder: input(AppColors.primary, 2),
        errorBorder: input(AppColors.danger),
        focusedErrorBorder: input(AppColors.danger, 2),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle:
            textTheme.bodyMedium?.copyWith(color: AppColors.textSubtle),
        labelStyle:
            textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primaryDark,
          side: const BorderSide(color: AppColors.tonalBorder),
          minimumSize: const Size(64, 48),
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: textTheme.labelLarge,
          shape: shape,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 1,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        labelStyle: textTheme.labelLarge,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: const Color(0x22000000),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 66,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.textMuted,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? textTheme.labelMedium?.copyWith(
                    color: AppColors.primary, fontWeight: FontWeight.w700)
                : textTheme.labelMedium),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.tonal,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: shape,
      ),
    );
  }
}
