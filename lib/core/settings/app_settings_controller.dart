import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted App Settings (Theme Light/Dark + Language Arabic/English).
class AppSettingsController extends ChangeNotifier {
  static const _kThemeKey = 'bawabet_mobile_theme_mode';
  static const _kLangKey = 'bawabet_mobile_lang';

  ThemeMode _themeMode = ThemeMode.light;
  String _lang = 'ar';

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;
  String get lang => _lang;
  bool get isAr => _lang == 'ar';
  TextDirection get textDirection => isAr ? TextDirection.rtl : TextDirection.ltr;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTheme = prefs.getString(_kThemeKey);
      if (savedTheme == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.light;
      }
      final savedLang = prefs.getString(_kLangKey);
      if (savedLang == 'en' || savedLang == 'ar') {
        _lang = savedLang!;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setDarkMode(bool dark) async {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeKey, dark ? 'dark' : 'light');
    } catch (_) {}
  }

  Future<void> setLang(String langCode) async {
    if (langCode != 'ar' && langCode != 'en') return;
    _lang = langCode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLangKey, langCode);
    } catch (_) {}
  }
}
