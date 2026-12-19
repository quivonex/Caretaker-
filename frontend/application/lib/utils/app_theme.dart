import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

/// Light "CareTaker Teal & Green" theme from the design images: bundled
/// Roboto font (no download on first start), teal header, white cards with
/// a thin border and 16px corners, pill buttons, and matching dialogs,
/// sheets, chips, menus and pickers. Colours come from [AppColors].
class AppTheme {
  AppTheme._();

  /// Bundled font family (see pubspec.yaml).
  static const String fontFamily = 'Roboto';

  /// Largest text size the system setting may ask for before layouts break.
  static const double maxTextScale = 1.2;

  /// Keeps the user's text size setting, but within a range the screens are
  /// designed for.
  static Widget clampTextScale(BuildContext context, Widget child) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: media.textScaler.clamp(
            minScaleFactor: 0.9, maxScaleFactor: maxTextScale),
      ),
      child: child,
    );
  }

  static ThemeData light() {
    const font = TextStyle(fontFamily: fontFamily);
    TextStyle s(double size, FontWeight weight, double lineHeight,
            {double spacing = 0, Color color = AppColors.text}) =>
        font.copyWith(
          fontSize: size,
          fontWeight: weight,
          height: lineHeight,
          letterSpacing: spacing,
          color: color,
        );

    // Roboto type scale of the design images: medium-weight headings,
    // 15px body, 12.5px captions.
    final textTheme = TextTheme(
      displayLarge: s(34, FontWeight.w700, 1.15, spacing: -0.5),
      displayMedium: s(30, FontWeight.w700, 1.15, spacing: -0.4),
      displaySmall: s(26, FontWeight.w500, 1.2, spacing: -0.2),
      headlineLarge: s(26, FontWeight.w500, 1.25, spacing: -0.2),
      headlineMedium: s(23, FontWeight.w500, 1.25, spacing: -0.2),
      headlineSmall: s(21, FontWeight.w500, 1.3, spacing: -0.1),
      titleLarge: s(19, FontWeight.w500, 1.3),
      titleMedium: s(16.5, FontWeight.w500, 1.35),
      titleSmall: s(15, FontWeight.w500, 1.35),
      bodyLarge: s(16, FontWeight.w400, 1.5, spacing: 0.15),
      bodyMedium: s(15, FontWeight.w400, 1.45, spacing: 0.1),
      bodySmall: s(13, FontWeight.w400, 1.4, color: AppColors.textMuted),
      labelLarge: s(15.5, FontWeight.w500, 1.25, spacing: 0.1),
      labelMedium: s(13, FontWeight.w500, 1.3, color: AppColors.textMuted),
      labelSmall: s(12, FontWeight.w500, 1.3, spacing: 0.2),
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
      onSecondaryContainer: const Color(0xFF2A3836),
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

    // Pill buttons, as in the design images.
    const shape = StadiumBorder();
    OutlineInputBorder input(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
      iconTheme: const IconThemeData(color: AppColors.textMuted, size: 22),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.primary,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.tonal,
        side: const BorderSide(color: AppColors.border),
        labelStyle: textTheme.labelMedium?.copyWith(color: AppColors.text),
        secondaryLabelStyle:
            textTheme.labelMedium?.copyWith(color: AppColors.primaryDark),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: const StadiumBorder(),
        checkmarkColor: AppColors.primaryDark,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: textTheme.bodyMedium,
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12))),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.text,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: Colors.white),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.primary : null),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? AppColors.primary : null),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textSubtle),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: AppColors.primary,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        todayBorder: const BorderSide(color: AppColors.primary),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.danger,
        textColor: Colors.white,
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textMuted,
        shape: Border(),
        collapsedShape: Border(),
      ),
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
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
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
          minimumSize: const Size(64, 50),
          shape: shape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primaryDark,
          side: const BorderSide(color: AppColors.tonalBorder),
          minimumSize: const Size(64, 50),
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: AppColors.border,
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
        actionTextColor: AppColors.primaryLight,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
