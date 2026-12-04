import 'package:home_widget/home_widget.dart';

import '../models/vocabulary_word.dart';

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

    await HomeWidget.updateWidget(androidName: 'WordBloomWidgetProvider');
  }
}
