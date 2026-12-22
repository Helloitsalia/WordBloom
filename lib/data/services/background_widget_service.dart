import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'widget_refresh_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    return WidgetRefreshService.refreshAll();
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
