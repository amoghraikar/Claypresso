import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact Claypresso design tokens mirrored from `src/styles/tokens.css`.
class ClayTheme {
  // Primary Palette
  static const Color espresso = Color(0xFF3E2A1F);
  static const Color warmBrown = Color(0xFF8D5A3C);
  static const Color blush = Color(0xFFE6A7A1);
  static const Color peach = Color(0xFFF6D9C8);
  static const Color ivory = Color(0xFFFFF6EE);

  // Supporting Palette
  static const Color cream = Color(0xFFF2E8DE);
  static const Color lightTaupe = Color(0xFFD8C9BC);
  static const Color mutedBrown = Color(0xFF6F5749);
  static const Color deepBrown = Color(0xFF281A14);

  // Neutrals & Surfaces
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE8DCD1);
  static const Color borderSubtle = Color(0xFFF0E6DC);
  static const Color textMuted = Color(0xFF8A7365);

  // Functional Palette (exact website sage/amber/terracotta)
  static const Color success = Color(0xFF557A61);
  static const Color successBg = Color(0xFFEDF3EF);
  static const Color warning = Color(0xFFA9793B);
  static const Color warningBg = Color(0xFFFAF4EB);
  static const Color danger = Color(0xFFA94C45);
  static const Color dangerBg = Color(0xFFFAEDEC);
  static const Color info = Color(0xFF5D7180);
  static const Color infoBg = Color(0xFFEEF3F6);

  // Keep alias for minimal churn in sub-widgets
  static const Color coral = warmBrown;
  static const Color deepBg = deepBrown;

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = espresso,
    double? letterSpacing = -0.4,
    double? height,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = espresso,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static List<BoxShadow> get clayCardShadow => [
        BoxShadow(
          color: espresso.withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: espresso.withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get clayButtonShadow => [
        BoxShadow(
          color: espresso.withValues(alpha: 0.18),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: warmBrown,
        primary: espresso,
        secondary: blush,
        tertiary: peach,
        surface: ivory,
      ),
      scaffoldBackgroundColor: ivory,
      fontFamily: GoogleFonts.dmSans().fontFamily,
      appBarTheme: AppBarTheme(
        backgroundColor: ivory,
        foregroundColor: espresso,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: espresso,
          letterSpacing: -0.3,
        ),
        shape: const Border(
          bottom: BorderSide(color: border, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1.2),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: espresso,
          foregroundColor: ivory,
          textStyle: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: espresso,
          side: const BorderSide(color: espresso, width: 1.4),
          textStyle: GoogleFonts.dmSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: warmBrown,
          textStyle: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cream,
        selectedColor: peach,
        labelStyle: GoogleFonts.dmSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: espresso,
        ),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        labelStyle: GoogleFonts.dmSans(
          color: mutedBrown,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: GoogleFonts.dmSans(
          color: textMuted,
          fontSize: 13.5,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.3),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border, width: 1.3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: warmBrown, width: 1.8),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ivory,
        surfaceTintColor: Colors.transparent,
        indicatorColor: peach,
        height: 68,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.dmSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: espresso,
            );
          }
          return GoogleFonts.dmSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: espresso, size: 22);
          }
          return const IconThemeData(color: textMuted, size: 22);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: espresso,
        contentTextStyle: GoogleFonts.dmSans(
          color: ivory,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
