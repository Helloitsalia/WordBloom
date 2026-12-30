import 'package:home_widget/home_widget.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/vocabulary_word.dart';
import '../models/widget_theme.dart';
import 'streak_service.dart';
import 'refresh_queue.dart';
import 'user_storage_service.dart';
import '../../features/garden/learning_progress_repository.dart';
import 'widget_theme_preferences.dart';

class WidgetService {
  static final RefreshQueue _streakQueue = RefreshQueue(
    refresh: () => _runProgressUpdate(_writeStreak, 'Streak'),
  );

  static final RefreshQueue _gardenQueue = RefreshQueue(
    refresh: () => _runProgressUpdate(_writeGarden, 'Garden'),
  );

  static Future<bool> _runProgressUpdate(
    Future<void> Function() update,
    String name,
  ) async {
    try {
      await update();
      return true;
    } catch (error) {
      debugPrint('$name widget update failed: $error');
      return false;
    }
  }

  static Future<void> updatePracticeWidgetsSafely() async {
    try {
      await Future.wait([_streakQueue.request(), _gardenQueue.request()]);
    } catch (error) {
      debugPrint('Practice widget synchronization failed: $error');
    }
  }

  static Future<void> updateDailyWord(VocabularyWord word) async {
    await HomeWidget.saveWidgetData<String>('daily_word', word.word);

    await HomeWidget.saveWidgetData<String>(
      'daily_word_details',
      word.cefrLevel,
    );

    await HomeWidget.saveWidgetData<String>(
      'daily_word_definition',
      word.definition,
    );

    final theme = await WidgetThemePreferences.loadTheme();

    await updateTheme(theme);
  }

  static Future<void> updateTheme(WidgetTheme theme) async {
    final effectiveTheme = await WidgetThemePreferences.loadTheme();

    theme = effectiveTheme;
    await HomeWidget.saveWidgetData<int>(
      'widget_background',
      theme.background.toSigned(32),
    );

    await HomeWidget.saveWidgetData<int>(
      'widget_foreground',
      theme.foreground.toSigned(32),
    );

    await HomeWidget.saveWidgetData<int>(
      'widget_accent',
      theme.accent.toSigned(32),
    );

    await Future.wait([
      HomeWidget.updateWidget(androidName: 'WordBloomWidgetProvider'),
      HomeWidget.updateWidget(androidName: 'WordBloomCompactWidgetProvider'),
    ]);
  }

  static Future<void> updateStreak() async {
    if (!await _streakQueue.request()) {
      throw StateError('Streak widget update failed.');
    }
  }

  static Future<void> _writeStreak() async {
    final today = DateTime.now();

    final snapshot = await StreakService.load(date: today);

    final streak = snapshot.currentStreak;
    final practicedToday = snapshot.practicedToday;
    final weeklyActivity = snapshot.weeklyActivity;

    final activity = weeklyActivity.map((active) => active ? '1' : '0').join();

    await HomeWidget.saveWidgetData<int>('streak_count', streak);

    await HomeWidget.saveWidgetData<bool>(
      'streak_practiced_today',
      practicedToday,
    );

    await HomeWidget.saveWidgetData<int>(
      'streak_today_index',
      today.weekday - 1,
    );

    await HomeWidget.saveWidgetData<String>('streak_weekly_activity', activity);

    await HomeWidget.updateWidget(androidName: 'WordBloomStreakWidgetProvider');
  }

  static const String _gardenThemeKey = 'wordbloom_garden_widget_theme';

  static final ValueNotifier<String> currentGardenTheme = ValueNotifier(
    'desert_bloom',
  );

  static Future<void> updateGarden() async {
    if (!await _gardenQueue.request()) {
      throw StateError('Garden widget update failed.');
    }
  }

  static Future<void> _writeGarden() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    await UserStorageService.ensureReady();

    final progress = await LearningProgressRepository.instance.loadProgress();

    final plantedCount = progress.plantedWordIds.length;

    final theme = prefs.getString(_gardenThemeKey) ?? 'desert_bloom';

    await HomeWidget.saveWidgetData<int>('garden_planted_count', plantedCount);

    await HomeWidget.saveWidgetData<String>('garden_widget_theme', theme);

    await HomeWidget.updateWidget(androidName: 'WordBloomGardenWidgetProvider');
  }

  static Future<void> updateGardenSafely() async {
    try {
      await updateGarden();
    } catch (error) {
      debugPrint('Garden widget update failed: $error');
    }
  }

  static Future<String> loadGardenTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final storedTheme = prefs.getString(_gardenThemeKey);
    final theme = storedTheme == 'blossom_cactus'
        ? 'blossom_cactus'
        : 'desert_bloom';

    currentGardenTheme.value = theme;
    return theme;
  }

  static Future<void> updateGardenTheme(String themeId) async {
    const supportedThemes = {'desert_bloom', 'blossom_cactus'};

    if (!supportedThemes.contains(themeId)) {
      throw ArgumentError('Unsupported Garden widget theme.');
    }

    final prefs = await SharedPreferences.getInstance();

    final saved = await prefs.setString(_gardenThemeKey, themeId);

    if (!saved) {
      throw StateError('Could not save Garden widget theme.');
    }

    currentGardenTheme.value = themeId;

    await updateGardenSafely();
  }
}
