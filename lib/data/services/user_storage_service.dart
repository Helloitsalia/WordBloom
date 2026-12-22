import 'package:flutter/foundation.dart';

import 'user_database_service.dart';
import 'user_data_migration_service.dart';
import 'user_data_maintenance_service.dart';
import 'legacy_preferences_cleanup_service.dart';

class UserStorageService {
  UserStorageService._();

  static Future<void>? _initialization;
  static Future<void>? _maintenance;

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

    await _ensureMaintenance();
  }

  static Future<void> _initialize() async {
    await UserDatabaseService.instance.initialize();

    await UserDataMigrationService.migrate();
  }

  static Future<void> _ensureMaintenance() async {
    final maintenance = _maintenance ??= _runMaintenance();

    try {
      await maintenance;
    } finally {
      if (identical(_maintenance, maintenance)) {
        _maintenance = null;
      }
    }
  }

  static Future<void> _runMaintenance() async {
    try {
      await LegacyPreferencesCleanupService.run();
    } catch (error) {
      debugPrint('Legacy preference cleanup failed: $error');
    }

    try {
      await UserDataMaintenanceService.run();
    } catch (error) {
      debugPrint('User data maintenance failed: $error');
    }
  }
}
