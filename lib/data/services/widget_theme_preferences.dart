import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/premium/membership_resolver.dart';
import '../models/widget_theme.dart';
import 'widget_theme_policy.dart';

class WidgetThemePreferences {
  static const String _themeKey = 'wordbloom_widget_theme';

  static final ValueNotifier<WidgetTheme> currentTheme = ValueNotifier(
    WidgetThemePolicy.fallbackTheme,
  );

  static Future<WidgetTheme> loadPreferredTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final stored = prefs.get(_themeKey);

    return WidgetTheme.fromId(stored is String ? stored : null);
  }

  static Future<WidgetTheme> loadTheme() async {
    final preferred = await loadPreferredTheme();
    final isPro = await MembershipResolver.loadIsPro();

    final effective = WidgetThemePolicy.resolve(preferred.id, isPro: isPro);

    currentTheme.value = effective;

    return effective;
  }

  static Future<void> saveTheme(WidgetTheme theme) async {
    final isPro = await MembershipResolver.loadIsPro();

    if (!WidgetThemePolicy.isKnownTheme(theme.id)) {
      throw ArgumentError('Unknown widget theme.');
    }

    if (!WidgetThemePolicy.canApply(theme.id, isPro: isPro)) {
      throw StateError('This widget theme requires Pro membership.');
    }

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setString(_themeKey, theme.id);

    if (!saved) {
      throw StateError('Could not save widget theme.');
    }

    await loadTheme();
  }
}
