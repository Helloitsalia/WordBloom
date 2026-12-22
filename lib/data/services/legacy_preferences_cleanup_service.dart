import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'user_database_service.dart';

class LegacyPreferencesCleanupService {
  LegacyPreferencesCleanupService._();

  static const String _migrationKey =
      'legacy_preferences_migration_v1';

  static const List<String> _legacyKeys = [
    'wordbloom_planted_words',
    'wordbloom_repeat_words',
    'wordbloom_correctly_practiced_words',
    'wordbloom_saved_word_ids',
    'wordbloom_leaf_balance',
    'wordbloom_scored_questions',
    'wordbloom_activity_days',
    'wordbloom_practice_date',
    'wordbloom_practice_used',
    'wordbloom_practice_bonus',
  ];

  static Future<void> run({Database? database}) async {
    final db =
        database ?? await UserDatabaseService.instance.database;

    final migration = await db.query(
      'app_metadata',
      where: 'key = ? AND value = ?',
      whereArgs: [_migrationKey, 'completed'],
      limit: 1,
    );

    if (migration.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    for (final key in _legacyKeys) {
      if (!prefs.containsKey(key)) continue;

      final removed = await prefs.remove(key);

      if (!removed) {
        throw StateError(
          'Could not remove legacy preference: $key',
        );
      }
    }

    await prefs.reload();

    if (_legacyKeys.any(prefs.containsKey)) {
      throw StateError('Legacy preference cleanup is incomplete.');
    }
  }
}
