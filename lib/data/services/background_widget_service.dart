import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'vocabulary_repository.dart';
import 'widget_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    try {
      final words = await VocabularyRepository().loadSelectedWords();

      if (words.isEmpty) {
        return true;
      }

      final today = DateTime.now();

      final dayNumber =
          DateTime.utc(
            today.year,
            today.month,
            today.day,
          ).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;

      final dailyWord = words[dayNumber % words.length];

      await WidgetService.updateDailyWord(dailyWord);

      return true;
    } catch (error) {
      debugPrint('Background widget update failed: $error');
      return false;
    }
  });
}

class BackgroundWidgetService {
  static Future<void> initialize() async {
    await Workmanager().initialize(callbackDispatcher);

    await Workmanager().registerPeriodicTask(
      'wordbloom_daily_widget',
      'updateDailyWord',
      frequency: const Duration(hours: 1),
    );
  }
}
