import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/services/background_widget_service.dart';
import 'data/services/widget_service.dart';
import 'data/services/user_storage_service.dart';
import 'features/saved/saved_words_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await UserStorageService.ensureReady();

  await SavedWordsController.instance.loadSavedWords();

  try {
    await BackgroundWidgetService.initialize();
  } catch (error) {
    debugPrint('Background service initialization failed: $error');
  }

  try {
    await WidgetService.updateStreak();
  } catch (error) {
    debugPrint('Initial streak update failed: $error');
  }
  await WidgetService.updateGardenSafely();

  runApp(const WordBloomApp());
}
