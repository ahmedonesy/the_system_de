// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class AriseTheme {
  AriseTheme._();

  static const Color bgVoid = Color(0xFF070B14);
  static const Color bgSurface = Color(0xFF0F172A);
  static const Color bgElevated = Color(0xFF16213A);
  static const Color borderCyan = Color(0xFF1E3A5F);

  static const Color neonCyan = Color(0xFF00E5FF);
  static const Color arcaneViolet = Color(0xFF8B5CF6);
  static const Color clinicalEmerald = Color(0xFF10B981);
  static const Color alertCrimson = Color(0xFFEF4444);
  static const Color goldRank = Color(0xFFF59E0B);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: neonCyan,
      onPrimary: Color(0xFF001F26),
      secondary: arcaneViolet,
      onSecondary: Colors.white,
      tertiary: clinicalEmerald,
      onTertiary: Color(0xFF002116),
      error: alertCrimson,
      onError: Colors.white,
      surface: bgSurface,
      onSurface: textPrimary,
      surfaceContainerHighest: bgElevated,
      outline: borderCyan,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgVoid,
      appBarTheme: const AppBarTheme(
        backgroundColor: bgVoid,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
      cardTheme: CardThemeData(
        color: bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderCyan, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bgSurface,
        indicatorColor: neonCyan.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? neonCyan : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? neonCyan : textSecondary,
            size: 22,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderCyan),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderCyan),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: neonCyan, width: 1.5),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: neonCyan,
          foregroundColor: const Color(0xFF001F26),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bgElevated,
        selectedColor: neonCyan.withValues(alpha: 0.2),
        side: const BorderSide(color: borderCyan),
        labelStyle: const TextStyle(color: textPrimary, fontSize: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  static Color rankColor(String rank) {
    switch (rank) {
      case 'Shadow Monarch':
        return const Color(0xFFC084FC);
      case 'S-Rank':
        return goldRank;
      case 'A-Rank':
        return alertCrimson;
      case 'B-Rank':
        return arcaneViolet;
      case 'C-Rank':
        return neonCyan;
      case 'D-Rank':
        return clinicalEmerald;
      default:
        return textSecondary;
    }
  }
}
