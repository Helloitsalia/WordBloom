import 'package:home_widget/home_widget.dart';

import '../models/vocabulary_word.dart';
import '../models/widget_theme.dart';
import 'streak_service.dart';
import 'widget_theme_preferences.dart';

class WidgetService {
  static Future<void> updateDailyWord(VocabularyWord word) async {
    await HomeWidget.saveWidgetData<String>('daily_word', word.word);

    await HomeWidget.saveWidgetData<String>(
      'daily_word_details',
      '${word.cefrLevel} \u00B7 ${word.partOfSpeech}',
    );

    await HomeWidget.saveWidgetData<String>(
      'daily_word_definition',
      word.definition,
    );

    final theme = await WidgetThemePreferences.loadTheme();

    await updateTheme(theme);
  }

  static Future<void> updateTheme(WidgetTheme theme) async {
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

    await HomeWidget.updateWidget(androidName: 'WordBloomWidgetProvider');
  }

  static Future<void> updateStreak() async {
    final today = DateTime.now();

    final streak = await StreakService.currentStreak(date: today);

    final practicedToday = await StreakService.practicedToday(date: today);

    final weeklyActivity = await StreakService.weeklyActivity(date: today);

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
}
