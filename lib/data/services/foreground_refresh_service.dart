import 'package:flutter/foundation.dart';

import '../../features/practice/daily_practice_controller.dart';
import '../../features/garden/leaf_points_controller.dart';
import 'user_storage_service.dart';
import 'widget_refresh_service.dart';

class ForegroundRefreshService {
  ForegroundRefreshService._();

  static Future<bool>? _pendingRefresh;

  static Future<bool> refresh() async {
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
      debugPrint('Foreground storage refresh failed: $error');
      return false;
    }

    var success = true;

    try {
      await LeafPointsController.instance.refresh();
    } catch (error) {
      debugPrint('LeafPoints refresh failed: $error');
      success = false;
    }

    try {
      await DailyPracticeController.instance.refresh();
    } catch (error) {
      debugPrint('Daily practice refresh failed: $error');
      success = false;
    }

    try {
      final widgetsUpdated = await WidgetRefreshService.refreshAll();

      if (!widgetsUpdated) {
        success = false;
      }
    } catch (error) {
      debugPrint('Foreground widget refresh failed: $error');
      success = false;
    }

    return success;
  }
}
