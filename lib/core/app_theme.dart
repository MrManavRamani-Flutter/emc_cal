import 'package:flutter/material.dart';

class AppTheme {
  // Preset Theme Colors Available to Users (Vibrant, Light & Dark categories)
  static const List<Map<String, String>> presetThemeColors = [
    // Vibrant / Classic
    {'name': 'Sapphire Blue', 'hex': '#0066FF', 'type': 'vibrant'},
    {'name': 'Royal Indigo', 'hex': '#4F46E5', 'type': 'vibrant'},
    {'name': 'Violet Purple', 'hex': '#7C3AED', 'type': 'vibrant'},
    {'name': 'Emerald Green', 'hex': '#059669', 'type': 'vibrant'},
    {'name': 'Crimson Ruby', 'hex': '#DC2626', 'type': 'vibrant'},
    {'name': 'Sunset Amber', 'hex': '#D97706', 'type': 'vibrant'},
    {'name': 'Ocean Teal', 'hex': '#0891B2', 'type': 'vibrant'},

    // Light / Pastel Palette (हल्के एवं शांत रंग)
    {'name': 'Soft Sky Blue (Light)', 'hex': '#38BDF8', 'type': 'light'},
    {'name': 'Mint Aqua (Light)', 'hex': '#34D399', 'type': 'light'},
    {'name': 'Lavender Mist (Light)', 'hex': '#A78BFA', 'type': 'light'},
    {'name': 'Golden Honey (Light)', 'hex': '#FBBF24', 'type': 'light'},
    {'name': 'Pastel Peach (Light)', 'hex': '#FB923C', 'type': 'light'},
    {'name': 'Rose Quartz (Light)', 'hex': '#F472B6', 'type': 'light'},
    {'name': 'Soft Cyan (Light)', 'hex': '#22D3EE', 'type': 'light'},

    // Dark / Deep Palette (गहरे एवं रॉयल रंग)
    {'name': 'Midnight Slate (Dark)', 'hex': '#334155', 'type': 'dark'},
    {'name': 'Deep Navy (Dark)', 'hex': '#1E3A8A', 'type': 'dark'},
    {'name': 'Forest Emerald (Dark)', 'hex': '#065F46', 'type': 'dark'},
    {'name': 'Dark Burgundy (Dark)', 'hex': '#881337', 'type': 'dark'},
    {'name': 'Charcoal Shadow (Dark)', 'hex': '#1F2937', 'type': 'dark'},
    {'name': 'Royal Indigo (Dark)', 'hex': '#3730A3', 'type': 'dark'},
  ];

  // Brand Colors
  static const Color primaryBlue = Color(0xFF0066FF);
  static const Color primaryBlueHover = Color(0xFF0052CC);
  static const Color primaryBlueLight = Color(0xFFEFF6FF);

  static const Color darkNavy = Color(0xFF0F172A);
  static const Color slateDark = Color(0xFF1E293B);
  static const Color slateMedium = Color(0xFF475569);
  static const Color slateLight = Color(0xFF64748B);
  static const Color slateBorder = Color(0xFFE2E8F0);
  static const Color slateBackground = Color(0xFFF8FAFC);
  static const Color white = Color(0xFFFFFFFF);

  // Dark Mode Base Colors (Deep Black-Shadow Matte Palette)
  static const Color darkScaffoldBg = Color(0xFF090C12);
  static const Color darkCardBg = Color(0xFF111622);
  static const Color darkSurfaceSubtle = Color(0xFF0D111A);
  static const Color darkBorder = Color(0xFF1E2636);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Status & Action Colors
  static const Color successGreen = Color(0xFF10B981);
  static const Color successGreenDark = Color(0xFF059669);
  static const Color successGreenLight = Color(0xFFECFDF5);

  static const Color dangerRed = Color(0xFFEF4444);
  static const Color dangerRedLight = Color(0xFFFEF2F2);
  static const Color dangerRedDark = Color(0xFFDC2626);

  static const Color purpleAccent = Color(0xFF9333EA);
  static const Color purpleLight = Color(0xFFFAF5FF);

  static const Color amberAccent = Color(0xFFD97706);
  static const Color amberLight = Color(0xFFFFFBEB);

  // Hex Color Parsing Helper
  static Color parseColor(String? hex, [Color fallback = primaryBlue]) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    String clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      clean = 'FF$clean';
    }
    if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      if (val != null) return Color(val);
    }
    return fallback;
  }

  /// Calculates guaranteed high-contrast text color on top of any background color.
  /// Prevents light accent colors from causing unreadable labels.
  static Color contrastText(Color bg) {
    return bg.computeLuminance() > 0.38 ? const Color(0xFF0F172A) : Colors.white;
  }

  /// Calculates secondary text color for muted labels on top of accent color
  static Color contrastSecondaryText(Color bg) {
    return bg.computeLuminance() > 0.38 ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
  }

  /// Checks if a color is light (luminance > 0.38)
  static bool isLightColor(Color c) => c.computeLuminance() > 0.38;

  // Unified App-Wide Layout & Typography Tokens (Single Source of Truth)
  static const double pagePaddingValue = 16.0;
  static const EdgeInsets pagePadding = EdgeInsets.all(pagePaddingValue);
  static const EdgeInsets cardPadding = EdgeInsets.all(14.0);
  static const double sectionGap = 14.0;
  static const double itemGap = 10.0;

  static TextStyle pageTitleStyle(BuildContext context) => TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w800,
        color: textPrimary(context),
        letterSpacing: -0.2,
      );

  static TextStyle sectionTitleStyle(BuildContext context) => TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: textPrimary(context),
      );

  static TextStyle subtitleStyle(BuildContext context) => TextStyle(
        fontSize: 11.5,
        color: textMuted(context),
      );

  static TextStyle kpiValueStyle(BuildContext context, {Color? color}) => TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.bold,
        color: color ?? textPrimary(context),
      );

  // Theme Helpers for Dynamic Styling
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static Color cardBg(BuildContext context) =>
      isDark(context) ? darkCardBg : white;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : slateBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : darkNavy;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : slateMedium;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : slateLight;

  static Color hintColor(BuildContext context) =>
      isDark(context) ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

  static Color surfaceSubtle(BuildContext context) =>
      isDark(context) ? darkSurfaceSubtle : slateBackground;

  static Color tableHeaderBg(BuildContext context) =>
      isDark(context) ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  static Color tableRowHover(BuildContext context) =>
      isDark(context) ? const Color(0xFF26354A) : const Color(0xFFF1F5F9);

  static Color tableRowSelected(BuildContext context) =>
      isDark(context) ? const Color(0xFF1D4ED8).withValues(alpha: 0.34) : const Color(0xFFDBEAFE);

  /// Centralized card container decoration used across all screens.
  static BoxDecoration cardDecoration(
    BuildContext context, {
    double radius = 12,
    Color? borderColor,
    Color? backgroundColor,
  }) =>
      BoxDecoration(
        color: backgroundColor ?? cardBg(context),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? border(context)),
      );

  /// Centralized compact status/shortcut pill decoration.
  static BoxDecoration pillDecoration(
    BuildContext context, {
    required Color color,
    double radius = 6,
    double bgAlpha = 0.12,
    double borderAlpha = 0.35,
  }) =>
      BoxDecoration(
        color: color.withValues(alpha: bgAlpha),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: color.withValues(alpha: borderAlpha)),
      );

  /// Centralized compact input decoration matching Production sheet density.
  static InputDecoration compactInputDecoration(
    BuildContext context, {
    String? hintText,
    String? labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    Color? fillColor,
    Color? borderColor,
  }) =>
      InputDecoration(
        hintText: hintText,
        labelText: labelText,
        hintStyle: TextStyle(fontSize: 11.5, color: hintColor(context)),
        labelStyle: TextStyle(fontSize: 11.5, color: textMuted(context)),
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        isDense: true,
        filled: true,
        fillColor: fillColor ?? surfaceSubtle(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor ?? border(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor ?? border(context)),
        ),
      );

  /// Returns a vivid, bold highlight color for selected items/buttons/rows.
  /// If the user's chosen theme accent is low-saturation (e.g. slate/grey/black/white),
  /// falls back to a crisp high-contrast blue so selections are always unmistakable.
  static Color boldHighlight(BuildContext context, [Color? preferredAccent]) {
    final base = preferredAccent ?? Theme.of(context).colorScheme.primary;
    final hsl = HSLColor.fromColor(base);
    if (hsl.saturation < 0.32 || hsl.lightness < 0.22 || hsl.lightness > 0.78) {
      return isDark(context) ? const Color(0xFF3B82F6) : const Color(0xFF2563EB);
    }
    return base;
  }

  // Dynamic ThemeData Generator
  static ThemeData getTheme({required bool isDark, Color? accentColor}) {
    final accent = accentColor ?? primaryBlue;

    if (isDark) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Segoe UI',
        primaryColor: accent,
        scaffoldBackgroundColor: darkScaffoldBg,
        colorScheme: ColorScheme.dark(
          primary: accent,
          surface: darkCardBg,
          surfaceTint: Colors.transparent,
          outline: darkBorder,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: darkTextPrimary, fontSize: 17, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(color: darkTextPrimary, fontSize: 15, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(color: darkTextPrimary, fontSize: 13, fontWeight: FontWeight.w600),
          titleSmall: TextStyle(color: darkTextPrimary, fontSize: 11.5, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(color: darkTextPrimary, fontSize: 12, fontWeight: FontWeight.w500),
          bodyMedium: TextStyle(color: darkTextSecondary, fontSize: 11.5),
          bodySmall: TextStyle(color: darkTextMuted, fontSize: 10.5),
          labelLarge: TextStyle(color: darkTextPrimary, fontSize: 12, fontWeight: FontWeight.w600),
          labelMedium: TextStyle(color: darkTextSecondary, fontSize: 11, fontWeight: FontWeight.w500),
        ),
        listTileTheme: const ListTileThemeData(
          dense: true,
          visualDensity: VisualDensity.compact,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: darkCardBg,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          titleTextStyle: const TextStyle(color: darkTextPrimary, fontSize: 15.5, fontWeight: FontWeight.bold),
          contentTextStyle: const TextStyle(color: darkTextSecondary, fontSize: 12.5),
        ),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: darkCardBg,
          surfaceTintColor: Colors.transparent,
          headerBackgroundColor: accent,
          headerForegroundColor: Colors.white,
          headerHeadlineStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white),
          headerHelpStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white70),
          dayStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          dayForegroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            if (states.contains(WidgetState.disabled)) return darkTextMuted;
            return darkTextPrimary;
          }),
          dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return null;
          }),
          todayForegroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return accent;
          }),
          todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return null;
          }),
          todayBorder: BorderSide(color: accent, width: 1.5),
          yearForegroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return darkTextPrimary;
          }),
          yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return accent;
            return null;
          }),
          cancelButtonStyle: TextButton.styleFrom(foregroundColor: darkTextSecondary),
          confirmButtonStyle: TextButton.styleFrom(
            foregroundColor: accent,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        timePickerTheme: TimePickerThemeData(
          backgroundColor: darkCardBg,
          hourMinuteColor: darkSurfaceSubtle,
          hourMinuteTextColor: darkTextPrimary,
          dayPeriodColor: darkSurfaceSubtle,
          dayPeriodTextColor: darkTextSecondary,
          dialHandColor: accent,
          dialBackgroundColor: darkSurfaceSubtle,
          dialTextColor: darkTextPrimary,
          entryModeIconColor: accent,
          cancelButtonStyle: TextButton.styleFrom(foregroundColor: darkTextSecondary),
          confirmButtonStyle: TextButton.styleFrom(
            foregroundColor: accent,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        cardTheme: CardThemeData(
          color: darkCardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: darkBorder, width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: darkSurfaceSubtle,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          labelStyle: const TextStyle(color: darkTextSecondary, fontSize: 11.5),
          hintStyle: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 11.5,
            fontWeight: FontWeight.normal,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(7),
            borderSide: const BorderSide(color: darkBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(7),
            borderSide: const BorderSide(color: darkBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(7),
            borderSide: BorderSide(color: accent, width: 1.8),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: contrastText(accent),
            elevation: 0,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: const Color(0xFF1E293B),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
          elevation: 8,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: darkSurfaceSubtle,
          selectedColor: HSLColor.fromColor(accent).saturation < 0.32 ||
                  HSLColor.fromColor(accent).lightness < 0.22 ||
                  HSLColor.fromColor(accent).lightness > 0.78
              ? const Color(0xFF3B82F6)
              : accent,
          secondarySelectedColor: HSLColor.fromColor(accent).saturation < 0.32 ||
                  HSLColor.fromColor(accent).lightness < 0.22 ||
                  HSLColor.fromColor(accent).lightness > 0.78
              ? const Color(0xFF3B82F6)
              : accent,
          checkmarkColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          labelPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          labelStyle: const TextStyle(color: darkTextSecondary, fontSize: 11.5, fontWeight: FontWeight.w500),
          secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
          side: const BorderSide(color: darkBorder),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Segoe UI',
      primaryColor: accent,
      scaffoldBackgroundColor: slateBackground,
      colorScheme: ColorScheme.light(
        primary: accent,
        surface: white,
        surfaceTint: Colors.transparent,
        outline: slateBorder,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: darkNavy, fontSize: 17, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: darkNavy, fontSize: 15, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: darkNavy, fontSize: 13, fontWeight: FontWeight.w600),
        titleSmall: TextStyle(color: darkNavy, fontSize: 11.5, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: slateDark, fontSize: 12, fontWeight: FontWeight.w500),
        bodyMedium: TextStyle(color: slateMedium, fontSize: 11.5),
        bodySmall: TextStyle(color: slateLight, fontSize: 10.5),
        labelLarge: TextStyle(color: darkNavy, fontSize: 12, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: slateMedium, fontSize: 11, fontWeight: FontWeight.w500),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: const TextStyle(color: darkNavy, fontSize: 15.5, fontWeight: FontWeight.bold),
        contentTextStyle: const TextStyle(color: slateDark, fontSize: 12.5),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: accent,
        headerForegroundColor: Colors.white,
        headerHeadlineStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white),
        headerHelpStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white70),
        dayStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          if (states.contains(WidgetState.disabled)) return slateLight;
          return darkNavy;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return accent;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
        todayBorder: BorderSide(color: accent, width: 1.5),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return darkNavy;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return null;
        }),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: slateMedium),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: white,
        hourMinuteColor: slateBackground,
        hourMinuteTextColor: darkNavy,
        dayPeriodColor: slateBackground,
        dayPeriodTextColor: slateMedium,
        dialHandColor: accent,
        dialBackgroundColor: slateBackground,
        dialTextColor: darkNavy,
        entryModeIconColor: accent,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: slateMedium),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      cardTheme: CardThemeData(
        color: white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: slateBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        labelStyle: const TextStyle(color: slateMedium, fontSize: 11.5),
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 11.5,
          fontWeight: FontWeight.normal,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: slateBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: slateBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide(color: accent, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: contrastText(accent),
          elevation: 0,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
        elevation: 8,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFF1F5F9),
        selectedColor: HSLColor.fromColor(accent).saturation < 0.32 ||
                HSLColor.fromColor(accent).lightness < 0.22 ||
                HSLColor.fromColor(accent).lightness > 0.78
            ? const Color(0xFF2563EB)
            : accent,
        secondarySelectedColor: HSLColor.fromColor(accent).saturation < 0.32 ||
                HSLColor.fromColor(accent).lightness < 0.22 ||
                HSLColor.fromColor(accent).lightness > 0.78
            ? const Color(0xFF2563EB)
            : accent,
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        labelPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(color: slateDark, fontSize: 11.5, fontWeight: FontWeight.w500),
        secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
        side: const BorderSide(color: slateBorder),
      ),
    );
  }

  // Backward compatibility
  static ThemeData get lightTheme => getTheme(isDark: false);
}
