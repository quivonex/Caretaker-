import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 light theme in the "Fresh Teal" colours: teal primary and
/// secondary, orange tertiary. Text uses the platform's standard font
/// (Roboto on Android and web, San Francisco on Apple, Segoe UI on Windows).
class AppTheme {
  AppTheme._();

  /// Full Material 3 colour scheme built from the logo colours.
  static const ColorScheme colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.tonal,
    onPrimaryContainer: AppColors.navy,
    primaryFixed: AppColors.tonal,
    primaryFixedDim: AppColors.tonalBorder,
    onPrimaryFixed: AppColors.navy,
    onPrimaryFixedVariant: AppColors.primary,
    secondary: AppColors.secondaryDark,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: Color(0xFF0B4F4B),
    tertiary: AppColors.accentDark,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.accentContainer,
    onTertiaryContainer: Color(0xFF5A2D00),
    error: AppColors.danger,
    onError: Colors.white,
    errorContainer: AppColors.dangerBg,
    onErrorContainer: Color(0xFF6E1612),
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    surfaceDim: Color(0xFFD5E6E3),
    surfaceBright: Colors.white,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF6FBFA),
    surfaceContainer: Color(0xFFEEF7F5),
    surfaceContainerHigh: Color(0xFFE7F2F0),
    surfaceContainerHighest: Color(0xFFE0EDEA),
    outline: Color(0xFF7D8D8A),
    outlineVariant: AppColors.border,
    shadow: Color(0xFF0B3B38),
    scrim: Color(0xFF082220),
    inverseSurface: Color(0xFF1B3331),
    onInverseSurface: Color(0xFFEAF6F4),
    inversePrimary: Color(0xFF7FDAD3),
    surfaceTint: AppColors.primary,
  );

  static ThemeData light() {
    // The platform's standard font (Roboto, San Francisco, Segoe UI...).
    final base = Typography.material2021(platform: defaultTargetPlatform)
        .black
        .bodyMedium!;
    final body = TextStyle(
        fontFamily: base.fontFamily,
        fontFamilyFallback: base.fontFamilyFallback);
    final heading = body;
    TextStyle s(TextStyle font, double size, FontWeight weight, double height,
            {double tracking = 0, Color color = AppColors.text}) =>
        font.copyWith(
          fontSize: size,
          fontWeight: weight,
          height: height / size,
          letterSpacing: tracking * size,
          color: color,
        );

    final textTheme = TextTheme(
      displayLarge: s(heading, 32, FontWeight.w700, 40, tracking: -0.02),
      displayMedium: s(heading, 26, FontWeight.w700, 34, tracking: -0.015),
      displaySmall: s(heading, 24, FontWeight.w600, 32, tracking: -0.01),
      headlineLarge: s(heading, 28, FontWeight.w700, 36, tracking: -0.02),
      headlineMedium: s(heading, 24, FontWeight.w700, 32, tracking: -0.015),
      headlineSmall: s(heading, 21, FontWeight.w600, 28, tracking: -0.01),
      titleLarge: s(heading, 18, FontWeight.w600, 26),
      titleMedium: s(body, 16, FontWeight.w600, 22),
      titleSmall: s(body, 14, FontWeight.w600, 20),
      bodyLarge: s(body, 16, FontWeight.w400, 24),
      bodyMedium: s(body, 14, FontWeight.w400, 20),
      bodySmall: s(body, 12, FontWeight.w400, 16, color: AppColors.textMuted),
      labelLarge: s(body, 14, FontWeight.w600, 20, tracking: 0.01),
      labelMedium: s(body, 12, FontWeight.w500, 16,
          tracking: 0.02, color: AppColors.textMuted),
      labelSmall: s(body, 11, FontWeight.w600, 14, tracking: 0.03),
    );

    const radius = 10.0;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: color, width: width),
        );
    const buttonSize = Size(64, 42);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: textTheme,
      // Browsers default to compact controls; keep the comfortable size.
      visualDensity: VisualDensity.standard,
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      iconTheme: const IconThemeData(color: AppColors.textMuted),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: const Color(0x1A009C95),
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.primary),
        actionsIconTheme: const IconThemeData(color: AppColors.primary),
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
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.primary,
        textColor: AppColors.text,
        selectedColor: AppColors.primary,
        selectedTileColor: AppColors.tonal,
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: input(Colors.transparent),
        enabledBorder: input(AppColors.border),
        focusedBorder: input(AppColors.primary, 2),
        errorBorder: input(AppColors.danger),
        focusedErrorBorder: input(AppColors.danger, 2),
        disabledBorder: input(AppColors.border.withValues(alpha: 0.6)),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textSubtle),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        floatingLabelStyle: textTheme.bodyMedium
            ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
        prefixIconColor: AppColors.textMuted,
        suffixIconColor: AppColors.textMuted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          minimumSize: buttonSize,
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          elevation: 1,
          shadowColor: const Color(0x330B3B38),
          minimumSize: buttonSize,
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.tonalBorder),
          minimumSize: buttonSize,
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
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16))),
        extendedTextStyle: TextStyle(fontWeight: FontWeight.w600),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.secondaryContainer,
        checkmarkColor: AppColors.secondaryDark,
        side: const BorderSide(color: AppColors.border),
        labelStyle: textTheme.labelLarge?.copyWith(color: AppColors.text),
        secondaryLabelStyle:
            textTheme.labelLarge?.copyWith(color: const Color(0xFF0B4F4B)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? AppColors.secondaryContainer
                  : AppColors.surface),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? const Color(0xFF0B4F4B)
                  : AppColors.textMuted),
          side: const WidgetStatePropertyAll(
              BorderSide(color: AppColors.tonalBorder)),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.textSubtle),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.secondary
                : AppColors.fieldFill),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.secondary
                : AppColors.tonalBorder),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primary
                : Colors.transparent),
        side: const BorderSide(color: AppColors.textSubtle, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textSubtle),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.tonal,
        thumbColor: AppColors.primary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textMuted,
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.border,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.secondaryDark
                : AppColors.textMuted)),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            textTheme.labelMedium?.copyWith(
                color: states.contains(WidgetState.selected)
                    ? AppColors.navy
                    : AppColors.textMuted,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.secondaryContainer,
        selectedIconTheme: const IconThemeData(color: AppColors.secondaryDark),
        unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
        selectedLabelTextStyle:
            textTheme.labelMedium?.copyWith(color: AppColors.navy),
        unselectedLabelTextStyle: textTheme.labelMedium,
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelLarge),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.accent,
        textColor: Colors.white,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: AppColors.tonalBorder,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: const Color(0x33009C95),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        titleTextStyle: heading.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: Colors.white,
        todayBorder: const BorderSide(color: AppColors.secondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.surface,
        dialHandColor: AppColors.primary,
        dialBackgroundColor: AppColors.tonal,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0x330B3B38),
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      menuTheme: const MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(AppColors.surface),
          surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: Colors.white),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.tonal,
        circularTrackColor: AppColors.tonal,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        actionTextColor: AppColors.accent,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: shape,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: const WidgetStatePropertyAll(AppColors.tonal),
        headingTextStyle: textTheme.labelLarge?.copyWith(color: AppColors.navy),
        dataTextStyle: textTheme.bodyMedium,
        dividerThickness: 1,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
            AppColors.primary.withValues(alpha: 0.35)),
        radius: const Radius.circular(8),
      ),
    );
  }
}
