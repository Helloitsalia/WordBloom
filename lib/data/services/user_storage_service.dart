import 'user_database_service.dart';
import 'user_data_migration_service.dart';

class UserStorageService {
  UserStorageService._();

  static Future<void>? _initialization;

  static Future<void> ensureReady() async {
    final initialization = _initialization ??= _initialize();

    try {
      await initialization;
    } catch (_) {
      if (identical(_initialization, initialization)) {
        _initialization = null;
      }

      rethrow;
    }
  }

  static Future<void> _initialize() async {
    await UserDatabaseService.instance.initialize();

    await UserDataMigrationService.migrate();
  }
}
