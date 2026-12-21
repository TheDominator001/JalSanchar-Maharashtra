import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryBlue = Color(0xFF0877C9);
  static const Color lightBlue = Color(0xFFEAF6FF);
  static const Color darkBlue = Color(0xFF064B7A);
  static const Color background = Color(0xFFF7FAFD);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: darkBlue,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}