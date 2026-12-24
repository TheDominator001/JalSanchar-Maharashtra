import 'package:flutter/material.dart';

/// Jal Sanchar visual style: deep green headers, rounded pale green
/// cards and the Laila typeface (which also covers Devanagari, so Marathi
/// and Hindi text uses the same font).
class AppTheme {
  static const String fontFamily = 'Laila';

  // Brand colours.
  static const Color primary = Color(0xFF1E5B34);
  static const Color dark = Color(0xFF17351F);
  static const Color light = Color(0xFFE9F4E4);
  static const Color lime = Color(0xFFCDEBB0);
  static const Color sky = Color(0xFFBFE4F5);
  static const Color sun = Color(0xFFFFD25E);
  static const Color terracotta = Color(0xFF9A3A1A);

  /// Water supply and work in progress, where green already means done.
  static const Color water = Color(0xFF1F6FA0);
  static const Color background = Color(0xFFF5FAF3);

  // Accent colours for tiles, status chips and notices.
  static const Color orange = Color(0xFFF39C1F);
  static const Color teal = Color(0xFF13A89E);
  static const Color green = Color(0xFF2EAA5C);
  static const Color red = Color(0xFFE5484D);
  static const Color purple = Color(0xFF7A4FD1);
  static const Color pink = Color(0xFFE0457B);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2F7D4F), primary],
  );

  static TextTheme _text(TextTheme base) => base.apply(fontFamily: fontFamily);

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: orange,
        surface: Colors.white,
      ),
    );

    return base.copyWith(
      textTheme: _text(base.textTheme),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFDCE8D8)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFC9D9C4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFC9D9C4)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: light,
        indicatorColor: lime,
        elevation: 8,
        shadowColor: Colors.black26,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? primary
                : const Color(0xFF3F5A47),
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primary
                : const Color(0xFF3F5A47),
          ),
        ),
      ),
    );
  }

  /// Black interface mode (module 31).
  static ThemeData get darkTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        surface: const Color(0xFF121212),
      ),
    );

    return base.copyWith(
      textTheme: _text(base.textTheme),
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF17351F),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1C1C1E),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
