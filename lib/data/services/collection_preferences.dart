import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CollectionPreferences {
  static const String everydayEnglish = 'most_common';
  static const String bookworm = 'literary';

  static const String _collectionsKey = 'wordbloom_selected_collections';

  static const String _onboardingKey = 'wordbloom_onboarding_completed';

  static const Set<String> availableCollections = {everydayEnglish, bookworm};

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Future<Set<String>> loadSelectedCollections() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    final saved = prefs.getStringList(_collectionsKey);

    if (saved == null) {
      return {everydayEnglish};
    }

    final selected = saved.where(availableCollections.contains).toSet();

    return selected.isEmpty ? {everydayEnglish} : selected;
  }

  static Future<void> saveSelectedCollections(Set<String> collections) async {
    final selected = collections.where(availableCollections.contains).toSet();

    if (selected.isEmpty) {
      throw ArgumentError('Select at least one collection.');
    }

    final previous = await loadSelectedCollections();

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setStringList(_collectionsKey, selected.toList());

    if (!saved) {
      throw StateError('Could not save collections.');
    }

    final changed =
        previous.length != selected.length || !previous.containsAll(selected);

    if (changed) {
      changes.value++;
    }
  }

  static Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_onboardingKey) ?? false;
  }

  static Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_onboardingKey, true);
  }
}
