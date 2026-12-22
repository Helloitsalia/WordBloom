import 'package:flutter/foundation.dart';

import 'daily_word_service.dart';
import 'user_storage_service.dart';
import 'vocabulary_repository.dart';
import 'widget_service.dart';

class WidgetRefreshService {
  WidgetRefreshService._();

  static Future<bool>? _pendingRefresh;

  static Future<bool> refreshAll() async {
    final refresh = _pendingRefresh ??= _refresh();

    try {
      return await refresh;
    } finally {
      if (identical(_pendingRefresh, refresh)) {
        _pendingRefresh = null;
      }
    }
  }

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
        await WidgetService.updateDailyWord(DailyWordService.select(words));
      }
    } catch (error) {
      debugPrint('Daily Word widget refresh failed: $error');
      success = false;
    }

    return success;
  }
}
