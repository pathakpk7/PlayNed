import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hangman_reimagined/platform/theme/playned_design_tokens.dart';

class AppTheme {
  static const Color darkBackground = PlayNedTokens.background;
  static const Color darkSurface = PlayNedTokens.surface;
  static const Color darkSurfaceElevated = PlayNedTokens.surfaceElevated;
  static const Color darkBorder = PlayNedTokens.border;

  static const Color paperText = PlayNedTokens.textPrimary;
  static const Color mutedInk = PlayNedTokens.textSecondary;

  static const Color goldAccent = PlayNedTokens.brandGold;
  static const Color terracottaAccent = PlayNedTokens.terracotta;
  static const Color sageSuccess = PlayNedTokens.sageGreen;

  static ThemeData get darkTheme {
    final baseTextTheme = GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: goldAccent,
        secondary: PlayNedTokens.brandElectric,
        surface: darkSurface,
        error: terracottaAccent,
        onSurface: paperText,
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 42,
          fontWeight: FontWeight.w700,
        ),
        displayMedium: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 32,
          fontWeight: FontWeight.w700,
        ),
        displaySmall: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: GoogleFonts.nunito(
          color: paperText,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
        bodyMedium: GoogleFonts.nunito(
          color: mutedInk,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
        labelLarge: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlayNedTokens.radiusMd),
          side: const BorderSide(color: darkBorder, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1.5,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBackground,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.fredoka(
          color: paperText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static ThemeData get lightTheme => darkTheme;
}
