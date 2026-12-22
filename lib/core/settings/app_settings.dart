import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide display preferences (module 31), saved on the device.
class AppSettings {
  AppSettings._();

  static const _themeKey = 'display_mode';
  static const _languageKey = 'app_language';

  /// Interface language: en, hi or mr (module 30). Defaults to English.
  static final ValueNotifier<String> language = ValueNotifier('en');

  /// White (light) or black (dark) interface. Defaults to white.
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(
    ThemeMode.light,
  );

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode.value = prefs.getString(_themeKey) == 'black'
        ? ThemeMode.dark
        : ThemeMode.light;
    final saved = prefs.getString(_languageKey);
    language.value = const ['en', 'hi', 'mr'].contains(saved) ? saved! : 'en';
  }

  static Future<void> setLanguage(String code) async {
    if (!const ['en', 'hi', 'mr'].contains(code)) return;
    language.value = code;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, code);
  }

  static Future<void> setDarkMode(bool dark) async {
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, dark ? 'black' : 'white');
  }
}
