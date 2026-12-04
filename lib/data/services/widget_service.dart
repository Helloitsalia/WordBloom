import 'package:home_widget/home_widget.dart';

import '../models/vocabulary_word.dart';
import '../models/widget_theme.dart';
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
}
