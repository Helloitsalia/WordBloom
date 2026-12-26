import 'package:flutter/foundation.dart';

import 'refresh_queue.dart';
import 'word_rotation_resolver.dart';
import 'word_rotation_service.dart';
import 'user_storage_service.dart';
import 'vocabulary_repository.dart';
import 'widget_service.dart';

class WidgetRefreshService {
  WidgetRefreshService._();

  static final RefreshQueue _queue = RefreshQueue(refresh: _refresh);

  static Future<bool> refreshAll() => _queue.request();

  static Future<bool> _refresh() async {
    try {
      await UserStorageService.ensureReady();
    } catch (error) {
      debugPrint('Widget storage initialization failed: $error');
      return false;
    }

    var success = true;

    try {
      await WidgetService.updateStreak();
    } catch (error) {
      debugPrint('Streak widget refresh failed: $error');
      success = false;
    }

    try {
      await WidgetService.updateGarden();
    } catch (error) {
      debugPrint('Garden widget refresh failed: $error');
      success = false;
    }

    try {
      final words = await VocabularyRepository().loadSelectedWords();

      if (words.isNotEmpty) {
        final interval = await WordRotationResolver.loadEffective();

        final word = WordRotationService.select(words, interval: interval);

        await WidgetService.updateDailyWord(word);
      }
    } catch (error) {
      debugPrint('Daily Word widget refresh failed: $error');
      success = false;
    }

    return success;
  }
}
