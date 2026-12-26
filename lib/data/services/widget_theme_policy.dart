import '../models/widget_theme.dart';

class WidgetThemePolicy {
  WidgetThemePolicy._();

  static const Set<String> premiumThemeIds = {
    'starry_night',
    'honey_bear',
    'little_owl',
    'dragon_tales',
    'flower_field',
    'cosmic_candy',
  };

  static WidgetTheme get fallbackTheme => WidgetTheme.themes.first;

  static bool isKnownTheme(String id) {
    return WidgetTheme.themes.any((theme) => theme.id == id);
  }

  static bool isPremium(String id) {
    return premiumThemeIds.contains(id);
  }

  static bool canApply(String id, {required bool isPro}) {
    if (!isKnownTheme(id)) return false;

    return isPro || !isPremium(id);
  }

  static WidgetTheme resolve(String? preferredId, {required bool isPro}) {
    if (preferredId == null || !canApply(preferredId, isPro: isPro)) {
      return fallbackTheme;
    }

    return WidgetTheme.fromId(preferredId);
  }

  static List<WidgetTheme> availableThemes({required bool isPro}) {
    return List.unmodifiable(
      WidgetTheme.themes.where((theme) => canApply(theme.id, isPro: isPro)),
    );
  }
}
