import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/widget_theme.dart';

class WidgetThemePreferences {
  static const String _themeKey = 'wordbloom_widget_theme';

  static final ValueNotifier<WidgetTheme> currentTheme = ValueNotifier(
    WidgetTheme.themes.first,
  );

  static Future<WidgetTheme> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final theme = WidgetTheme.fromId(prefs.getString(_themeKey));
    currentTheme.value = theme;

    return theme;
  }

  static Future<void> saveTheme(WidgetTheme theme) async {
    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setString(_themeKey, theme.id);

    if (!saved) {
      throw StateError('Could not save widget theme.');
    }

    currentTheme.value = theme;
  }
}
