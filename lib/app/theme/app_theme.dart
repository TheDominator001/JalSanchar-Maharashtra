import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/settings/app_settings.dart';

/// Jal Sanchar visual style: deep green headers, rounded pale green
/// cards and the Mukta typeface (which also covers Devanagari, so Marathi
/// and Hindi text uses the same font).
class AppTheme {
  static const String fontFamily = 'Mukta';

  // Brand colours.
  static const Color primary = Color(0xFF1E5B34);
  static const Color dark = Color(0xFF17351F);
  static const Color light = Color(0xFFE9F4E4);
  static const Color muted = Color(0xFF3F5A47);
  static const Color lime = Color(0xFFCDEBB0);
  static const Color sky = Color(0xFFBFE4F5);
  static const Color sun = Color(0xFFFFD25E);
  static const Color terracotta = Color(0xFF9A3A1A);

  /// Water supply and work in progress, where green already means done.
  static const Color water = Color(0xFF1F6FA0);
  static const Color background = Color(0xFFF5FAF3);

  // Accent colours for tiles, status chips and notices.
  static const Color orange = Color(0xFFA65500);
  static const Color teal = Color(0xFF0F766E);
  static const Color green = Color(0xFF197A3F);
  static const Color red = Color(0xFFC62F35);
  static const Color purple = Color(0xFF7A4FD1);
  static const Color pink = Color(0xFFE0457B);

  /// True while the reader has chosen the black look.
  static bool get isBlack => AppSettings.themeMode.value == ThemeMode.dark;

  /// Colour for text and icons: [color] itself in the white look, and a
  /// lighter shade of it in the black look, so that it stays readable.
  static Color ink(Color color) {
    if (!isBlack) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(hsl.lightness.clamp(0.78, 1))
        .withSaturation(hsl.saturation.clamp(0, 0.75))
        .toColor();
  }

  /// Colour for cards and panels. Pale colours turn dark in the black look;
  /// strong colours, which carry white text, stay as they are.
  static Color fill(Color color) {
    if (!isBlack || color.a < 1 || color.computeLuminance() < 0.45) {
      return color;
    }
    if (color == Colors.white) return blackCard;
    if (color == light || color == lime) return blackPanel;
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(0.17)
        .withSaturation(hsl.saturation.clamp(0, 0.3))
        .toColor();
  }

  /// Colour for borders and dividers.
  static Color line(Color color) {
    if (!isBlack) return color;
    return color.computeLuminance() < 0.45 ? ink(color) : blackLine;
  }

  static const Color blackCard = Color(0xFF1A211C);
  static const Color blackPanel = Color(0xFF21352A);
  static const Color blackLine = Color(0xFF465249);

  static TextTheme _text(TextTheme base) => base
      .merge(
        const TextTheme(
          bodyLarge: TextStyle(fontSize: 18, letterSpacing: 0),
          bodyMedium: TextStyle(fontSize: 17, letterSpacing: 0),
          bodySmall: TextStyle(fontSize: 15, letterSpacing: 0),
          titleMedium: TextStyle(fontSize: 18, letterSpacing: 0),
          titleSmall: TextStyle(fontSize: 17, letterSpacing: 0),
          labelLarge: TextStyle(
            fontSize: 17,
            letterSpacing: 0,
            fontWeight: FontWeight.w600,
          ),
          labelMedium: TextStyle(fontSize: 15, letterSpacing: 0),
          labelSmall: TextStyle(fontSize: 14, letterSpacing: 0),
        ),
      )
      .apply(fontFamily: fontFamily);

  static ThemeData get lightTheme => _theme(black: false);
  static ThemeData get blackTheme => _theme(black: true);

  static ThemeData _theme({required bool black}) {
    final card = black ? blackCard : Colors.white;
    final border = black ? blackLine : const Color(0xFFC9D9C4);
    final selected = black ? lime : primary;
    final unselected = black ? const Color(0xFFC5D3C8) : muted;
    final base = ThemeData(
      brightness: black ? Brightness.dark : Brightness.light,
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: black ? Brightness.dark : Brightness.light,
        primary: black ? const Color(0xFF9AD8AD) : primary,
        secondary: black ? const Color(0xFFFFB870) : orange,
        surface: card,
      ),
    );

    return base.copyWith(
      textTheme: _text(base.textTheme),
      scaffoldBackgroundColor: black ? Colors.black : background,
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: dark,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          color: Colors.white,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: black ? blackLine : const Color(0xFFDCE8D8)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: black ? blackCard : light,
        indicatorColor: black ? primary : lime,
        elevation: 8,
        shadowColor: Colors.black26,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            letterSpacing: 0,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? selected
                : unselected,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? selected
                : unselected,
          ),
        ),
      ),
    );
  }
}
