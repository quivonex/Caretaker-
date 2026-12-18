import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Light "Fresh Teal" theme in a simple, sober style: Inter text, white
/// top bar, cards with a hairline border, pill buttons. Colours come from
/// [AppColors].
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const font = TextStyle();
    TextStyle s(double size, FontWeight weight, double lineHeight,
            {double spacing = 0, Color color = AppColors.text}) =>
        font.copyWith(
          fontSize: size,
          fontWeight: weight,
          height: lineHeight,
          letterSpacing: spacing,
          color: color,
        );

    // One calm type scale: bold headings, relaxed 14.5px body text.
    final textTheme = GoogleFonts.interTextTheme(TextTheme(
      displayLarge: s(34, FontWeight.w700, 1.15, spacing: -0.6),
      displayMedium: s(30, FontWeight.w700, 1.15, spacing: -0.5),
      displaySmall: s(26, FontWeight.w700, 1.2, spacing: -0.4),
      headlineLarge: s(26, FontWeight.w700, 1.25, spacing: -0.4),
      headlineMedium: s(23, FontWeight.w700, 1.25, spacing: -0.4),
      headlineSmall: s(20, FontWeight.w700, 1.3, spacing: -0.3),
      titleLarge: s(18, FontWeight.w700, 1.3, spacing: -0.2),
      titleMedium: s(16, FontWeight.w600, 1.35, spacing: -0.1),
      titleSmall: s(14.5, FontWeight.w600, 1.35),
      bodyLarge: s(15.5, FontWeight.w400, 1.5),
      bodyMedium: s(14.5, FontWeight.w400, 1.45),
      bodySmall: s(13, FontWeight.w400, 1.4, color: AppColors.textMuted),
      labelLarge: s(15, FontWeight.w600, 1.25),
      labelMedium: s(13, FontWeight.w500, 1.3, color: AppColors.textMuted),
      labelSmall: s(12, FontWeight.w500, 1.3, spacing: 0.1),
    ));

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

    // Pill buttons everywhere.
    const shape = StadiumBorder();
    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerTheme:
          const DividerThemeData(color: AppColors.border, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: input(AppColors.border),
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
        titleTextStyle: textTheme.titleLarge,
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
