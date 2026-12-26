import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/services/background_widget_service.dart';
import 'data/services/widget_refresh_service.dart';
import 'data/services/user_storage_service.dart';
import 'features/saved/saved_words_controller.dart';
import 'features/premium/entitlement_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await EntitlementService.instance.initializeDebugMembership();

  await UserStorageService.ensureReady();
  await SavedWordsController.instance.loadSavedWords();

  runApp(const WordBloomApp());

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initializeBackgroundServices());
  });
}

Future<void> _initializeBackgroundServices() async {
  try {
    await BackgroundWidgetService.initialize();
  } catch (error) {
    debugPrint('Background service initialization failed: $error');
  }

  try {
    await WidgetRefreshService.refreshAll();
  } catch (error) {
    debugPrint('Startup widget refresh failed: $error');
  }
}
