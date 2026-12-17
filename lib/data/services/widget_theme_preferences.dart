import 'package:shared_preferences/shared_preferences.dart';

import '../models/widget_theme.dart';

class WidgetThemePreferences {
  static const String _themeKey = 'wordbloom_widget_theme';

  static Future<WidgetTheme> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    return WidgetTheme.fromId(prefs.getString(_themeKey));
  }

  static Future<void> saveTheme(WidgetTheme theme) async {
    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setString(_themeKey, theme.id);

    if (!saved) {
      throw StateError('Could not save widget theme.');
    }
  }
}
