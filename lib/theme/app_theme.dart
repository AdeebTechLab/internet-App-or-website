import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: Color(0xFF004AC6),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFF2563EB),
        onPrimaryContainer: Color(0xFFEEEFFF),
        secondary: Color(0xFF00668A),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFF40C2FD),
        onSecondaryContainer: Color(0xFF004D6A),
        tertiary: Color(0xFF943700),
        onTertiary: Color(0xFFFFFFFF),
        tertiaryContainer: Color(0xFFBC4800),
        onTertiaryContainer: Color(0xFFFFEDE6),
        error: Color(0xFFBA1A1A),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFFDAD6),
        onErrorContainer: Color(0xFF93000A),
        surface: Color(0xFFF8F9FF),
        onSurface: Color(0xFF0B1C30),
        surfaceContainerHighest: Color(0xFFD3E4FE),
        onSurfaceVariant: Color(0xFF434655),
        outline: Color(0xFF737686),
        outlineVariant: Color(0xFFC3C6D7),
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F9FF),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.poppins(
          fontSize: 48,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.96,
          color: const Color(0xFF0B1C30),
        ),
        headlineLarge: GoogleFonts.poppins(
          fontSize: 32,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.32,
          color: const Color(0xFF0B1C30),
        ),
        headlineMedium: GoogleFonts.poppins(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF0B1C30),
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w400,
          color: const Color(0xFF0B1C30),
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: const Color(0xFF0B1C30),
        ),
        labelMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.14,
          color: const Color(0xFF0B1C30),
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF0B1C30),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF004AC6),
          foregroundColor: Colors.white,
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF004AC6)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
