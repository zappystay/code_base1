import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // ─── Netflix-inspired Cinematic Palette ──────────────────────────────────────
  /// Deep cinematic black — main scaffold background
  static const Color backgroundDark = Color(0xFF0A0A0A);

  /// Slightly elevated surface
  static const Color surfaceDark = Color(0xFF141414);

  /// Card background
  static const Color cardDark = Color(0xFF1A1A1A);

  /// Elevated card (modals, sheets)
  static const Color elevatedDark = Color(0xFF222222);

  /// Netflix Red — primary brand colour
  static const Color primaryDark = Color(0xFFE50914);

  /// Deeper red for pressed states
  static const Color primaryVariantDark = Color(0xFFB81D24);

  /// Accent gold for highlights
  static const Color accentDark = Color(0xFFE5A00D);

  static const Color secondaryDark = Color(0xFFE5A00D);
  static const Color secondaryVariantDark = Color(0xFFB8800A);
  static const Color errorDark = Color(0xFFFF6B6B);
  static const Color onPrimaryDark = Color(0xFFFFFFFF);
  static const Color onSecondaryDark = Color(0xFF0A0A0A);
  static const Color onBackgroundDark = Color(0xFFFFFFFF);
  static const Color onSurfaceDark = Color(0xFFE5E5E5);
  static const Color onErrorDark = Color(0xFFFFFFFF);

  // ─── Light palette (kept for compatibility) ───────────────────────────────────
  static const Color primaryLight = Color(0xFF141414);
  static const Color primaryVariantLight = Color(0xFF1A1A1A);
  static const Color secondaryLight = Color(0xFFE5A00D);
  static const Color secondaryVariantLight = Color(0xFFB8800A);
  static const Color backgroundLight = Color(0xFF0A0A0A);
  static const Color surfaceLight = Color(0xFF141414);
  static const Color errorLight = Color(0xFFE50914);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color onSecondaryLight = Color(0xFF0A0A0A);
  static const Color onBackgroundLight = Color(0xFFFFFFFF);
  static const Color onSurfaceLight = Color(0xFFE5E5E5);
  static const Color onErrorLight = Color(0xFFFFFFFF);

  // ─── Shared semantic ─────────────────────────────────────────────────────────
  static const Color successColor = Color(0xFF4ADE80);
  static const Color warningColor = Color(0xFFE5A00D);

  // ─── Dark text ───────────────────────────────────────────────────────────────
  static const Color textHighEmphasisDark = Color(0xFFFFFFFF);
  static const Color textMediumEmphasisDark = Color(0xFF999999);
  static const Color textDisabledDark = Color(0xFF555555);
  static const Color borderDark = Color(0xFF2A2A2A);
  static const Color dividerDark = Color(0xFF2A2A2A);
  static const Color shadowDark = Color(0x88000000);

  // ─── Light text (same as dark for unified dark theme) ────────────────────────
  static const Color textHighEmphasisLight = Color(0xFFFFFFFF);
  static const Color textMediumEmphasisLight = Color(0xFF999999);
  static const Color textDisabledLight = Color(0xFF555555);
  static const Color borderLight = Color(0xFF2A2A2A);
  static const Color dividerLight = Color(0xFF2A2A2A);
  static const Color shadowLight = Color(0x88000000);

  // ─── Legacy aliases ───────────────────────────────────────────────────────────
  static const Color primaryVariantLight2 = primaryVariantLight;
  static const Color cardLight = cardDark;
  static const Color dialogLight = cardDark;
  static const Color dialogDark = cardDark;
  static const Color borderColor = borderDark;
  static const Color textPrimary = textHighEmphasisDark;
  static const Color textSecondary = textMediumEmphasisDark;
  static const Color goldLight = Color(0xFF2A2010);
  static const Color goldDark = Color(0xFF2A2010);

  // ─── Shadows ─────────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.5),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get darkCardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.6),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: const Color(0xFFE50914).withValues(alpha: 0.05),
      blurRadius: 1,
      offset: const Offset(0, 0),
    ),
  ];

  // ─── Unified Dark Theme (Netflix-style) ──────────────────────────────────────
  static ThemeData get lightTheme => _buildTheme();
  static ThemeData get darkTheme => _buildTheme();

  static ThemeData _buildTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: primaryDark,
        onPrimary: onPrimaryDark,
        primaryContainer: Color(0xFF2A0A0D),
        onPrimaryContainer: primaryDark,
        secondary: secondaryDark,
        onSecondary: onSecondaryDark,
        secondaryContainer: Color(0xFF2A2010),
        onSecondaryContainer: secondaryDark,
        tertiary: accentDark,
        onTertiary: onPrimaryDark,
        tertiaryContainer: Color(0xFF1A1A0A),
        onTertiaryContainer: accentDark,
        error: errorDark,
        onError: onErrorDark,
        surface: surfaceDark,
        onSurface: onSurfaceDark,
        onSurfaceVariant: textMediumEmphasisDark,
        outline: borderDark,
        outlineVariant: borderDark,
        shadow: shadowDark,
        scrim: shadowDark,
        inverseSurface: Color(0xFFE5E5E5),
        onInverseSurface: Color(0xFF0A0A0A),
        inversePrimary: primaryDark,
      ),
      scaffoldBackgroundColor: backgroundDark,
      cardColor: cardDark,
      dividerColor: dividerDark,
      appBarTheme: AppBarThemeData(
        backgroundColor: backgroundDark,
        foregroundColor: onBackgroundDark,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textHighEmphasisDark,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceDark,
        selectedItemColor: primaryDark,
        unselectedItemColor: textMediumEmphasisDark,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryDark,
        foregroundColor: onPrimaryDark,
        elevation: 4,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: onPrimaryDark,
          backgroundColor: primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          side: const BorderSide(color: primaryDark, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryDark,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textTheme: _buildTextTheme(),
      inputDecorationTheme: InputDecorationThemeData(
        fillColor: cardDark,
        filled: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: borderDark, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: borderDark, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: primaryDark, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: errorDark, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: errorDark, width: 1.5),
        ),
        labelStyle: GoogleFonts.dmSans(
          color: textMediumEmphasisDark,
          fontSize: 14,
        ),
        hintStyle: GoogleFonts.dmSans(color: textDisabledDark, fontSize: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primaryDark : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? primaryDark.withValues(alpha: 0.4)
              : null,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primaryDark : null,
        ),
        checkColor: WidgetStateProperty.all(onPrimaryDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primaryDark : null,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primaryDark,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primaryDark,
        thumbColor: primaryDark,
        overlayColor: primaryDark.withValues(alpha: 0.2),
        inactiveTrackColor: primaryDark.withValues(alpha: 0.3),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primaryDark,
        unselectedLabelColor: textMediumEmphasisDark,
        indicatorColor: primaryDark,
        labelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: cardDark,
          borderRadius: BorderRadius.circular(8),
          border: const Border.fromBorderSide(BorderSide(color: borderDark)),
        ),
        textStyle: GoogleFonts.dmSans(color: onSurfaceDark, fontSize: 12),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: cardDark,
        contentTextStyle: GoogleFonts.dmSans(
          color: onSurfaceDark,
          fontSize: 14,
        ),
        actionTextColor: primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
          side: const BorderSide(color: borderDark),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: dividerDark,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardDark,
        selectedColor: primaryDark.withValues(alpha: 0.2),
        labelStyle: GoogleFonts.dmSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: onSurfaceDark,
        ),
        side: const BorderSide(color: borderDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: cardDark),
    );
  }

  static TextTheme _buildTextTheme() {
    const Color high = textHighEmphasisDark;
    const Color medium = textMediumEmphasisDark;
    const Color disabled = textDisabledDark;

    return TextTheme(
      displayLarge: GoogleFonts.dmSans(
        fontSize: 96,
        fontWeight: FontWeight.w300,
        color: high,
        letterSpacing: -1.5,
      ),
      displayMedium: GoogleFonts.dmSans(
        fontSize: 60,
        fontWeight: FontWeight.w300,
        color: high,
        letterSpacing: -0.5,
      ),
      displaySmall: GoogleFonts.dmSans(
        fontSize: 48,
        fontWeight: FontWeight.w400,
        color: high,
      ),
      headlineLarge: GoogleFonts.dmSans(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        color: high,
        letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.dmSans(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        color: high,
      ),
      headlineSmall: GoogleFonts.dmSans(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: high,
      ),
      titleLarge: GoogleFonts.dmSans(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: high,
        letterSpacing: -0.2,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: high,
      ),
      titleSmall: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: high,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: high,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: high,
      ),
      bodySmall: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: medium,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: high,
        letterSpacing: 0.5,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: medium,
      ),
      labelSmall: GoogleFonts.dmSans(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: disabled,
        letterSpacing: 1.0,
      ),
    );
  }
}

/// Convenience extension — use `context.cs` instead of `Theme.of(context).colorScheme`
extension ThemeContext on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  ThemeData get th => Theme.of(this);
  bool get isDark => true; // Always dark — Netflix-style

  // Semantic shortcuts — always dark
  Color get bgColor => AppTheme.backgroundDark;
  Color get surfColor => AppTheme.surfaceDark;
  Color get cardColor => AppTheme.cardDark;
  Color get primaryCol => AppTheme.primaryDark;
  Color get secondaryCol => AppTheme.secondaryDark;
  Color get textHigh => AppTheme.textHighEmphasisDark;
  Color get textMed => AppTheme.textMediumEmphasisDark;
  Color get borderCol => AppTheme.borderDark;
  Color get dividerCol => AppTheme.dividerDark;
  Color get goldTint => AppTheme.goldDark;
}
