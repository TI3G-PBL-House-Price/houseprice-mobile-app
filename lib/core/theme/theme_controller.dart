import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mengelola preferensi mode tampilan aplikasi (Sistem / Terang / Gelap).
class ThemeController {
  ThemeController._();

  static const String _prefKey = 'app_theme_mode';

  static final ValueNotifier<ThemeMode> themeMode =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  /// Membaca preferensi tema tersimpan saat startup aplikasi.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      themeMode.value = _parseThemeMode(saved);
    } catch (_) {
      themeMode.value = ThemeMode.system;
    }
  }

  /// Mengubah dan menyimpan mode tema secara persisten.
  static Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, _encodeThemeMode(mode));
    } catch (_) {}
  }

  /// Mereset tema ke default sistem untuk kebutuhan pengujian unit/widget.
  static void resetForTest() {
    themeMode.value = ThemeMode.system;
  }

  static ThemeMode _parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String _encodeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
