import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'vocabulary_repository.dart';
import 'widget_service.dart';
import 'user_storage_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    try {
      await UserStorageService.ensureReady();
    } catch (error) {
      debugPrint('Background storage initialization failed: $error');
      return false;
    }

    bool success = true;

    try {
      await WidgetService.updateStreak();
    } catch (error) {
      debugPrint('Background streak update failed: $error');
      success = false;
    }

    try {
      await WidgetService.updateGarden();
    } catch (error) {
      debugPrint('Background Garden update failed: $error');
      success = false;
    }

    try {
      final words = await VocabularyRepository().loadSelectedWords();

      if (words.isNotEmpty) {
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
      }
    } catch (error) {
      debugPrint('Background widget update failed: $error');
      success = false;
    }

    return success;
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
