import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'user_database_service.dart';

class UserDataMigrationService {
  static const String _migrationKey = 'legacy_preferences_migration_v1';

  static bool _isValidWordId(String value) {
    return value.trim().isNotEmpty;
  }

  static List<String> _readStringList(SharedPreferences prefs, String key) {
    final value = prefs.get(key);

    if (value == null) return [];

    if (value is! List || value.any((item) => item is! String)) {
      throw StateError('Invalid legacy preference type: $key');
    }

    return value.cast<String>().toList();
  }

  static int _readInt(SharedPreferences prefs, String key) {
    final value = prefs.get(key);

    if (value == null) return 0;

    if (value is! int) {
      throw StateError('Invalid legacy preference type: $key');
    }

    return value;
  }

  static String? _readString(SharedPreferences prefs, String key) {
    final value = prefs.get(key);

    if (value == null) return null;

    if (value is! String) {
      throw StateError('Invalid legacy preference type: $key');
    }

    return value;
  }

  static bool _isValidDate(String value) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      return false;
    }

    final date = DateTime.tryParse(value);

    return date != null && date.toIso8601String().substring(0, 10) == value;
  }

  static Future<void> migrate({Database? database}) async {
    final db = database ?? await UserDatabaseService.instance.database;
    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    await db.transaction((txn) async {
      final completed = await txn.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: [_migrationKey],
        limit: 1,
      );

      if (completed.isNotEmpty) {
        if (completed.single['value'] == 'completed') return;

        throw StateError('Invalid user data migration marker.');
      }

      final planted = (_readStringList(
        prefs,
        'wordbloom_planted_words',
      )).where(_isValidWordId).toSet();

      final repeat = (_readStringList(
        prefs,
        'wordbloom_repeat_words',
      )).where(_isValidWordId).toSet();

      final correct = (_readStringList(
        prefs,
        'wordbloom_correctly_practiced_words',
      )).where(_isValidWordId).toSet();

      final saved = (_readStringList(
        prefs,
        'wordbloom_saved_word_ids',
      )).where(_isValidWordId).toSet();

      final balance = _readInt(prefs, 'wordbloom_leaf_balance');

      final scored = _readStringList(prefs, 'wordbloom_scored_questions');

      final activityDays = (_readStringList(
        prefs,
        'wordbloom_activity_days',
      )).where(_isValidDate).toSet();

      final practiceDate = _readString(prefs, 'wordbloom_practice_date');

      final used = _readInt(prefs, 'wordbloom_practice_used');

      final bonus = _readInt(prefs, 'wordbloom_practice_bonus');

      // Resolve legacy overlap in favor of planted status.
      repeat.removeAll(planted);

      final allLearningIds = {...planted, ...repeat, ...correct};

      final batch = txn.batch();

      for (final id in allLearningIds) {
        batch.insert('learning_progress', {
          'word_id': id,
          'status': planted.contains(id)
              ? 'planted'
              : repeat.contains(id)
              ? 'repeat'
              : 'unlearned',
          'practiced_correctly': correct.contains(id) ? 1 : 0,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      }

      for (final id in saved) {
        batch.insert('saved_words', {
          'word_id': id,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      }

      final safeBalance = balance < 0 ? 0 : balance;

      batch.update(
        'leaf_balance',
        {'balance': safeBalance},
        where: 'id = ?',
        whereArgs: [1],
      );

      var scoredCount = 0;

      for (final entry in scored.toSet()) {
        final separator = entry.indexOf(':');

        if (separator <= 0) continue;

        final date = entry.substring(0, separator);
        final wordId = entry.substring(separator + 1);

        if (!_isValidDate(date) || !_isValidWordId(wordId)) {
          continue;
        }

        batch.insert('scored_words', {
          'activity_date': date,
          'word_id': wordId,
        }, conflictAlgorithm: ConflictAlgorithm.abort);

        scoredCount++;
        activityDays.add(date);
      }

      final hasPracticeDate =
          practiceDate != null && _isValidDate(practiceDate);

      final safeUsed = used < 0 ? 0 : used;
      final safeBonus = bonus < 0 ? 0 : bonus;

      if (hasPracticeDate) {
        batch.insert('daily_practice', {
          'activity_date': practiceDate,
          'used_questions': safeUsed,
          'bonus_questions': safeBonus,
        }, conflictAlgorithm: ConflictAlgorithm.abort);

        if (used > 0) {
          activityDays.add(practiceDate);
        }
      }

      for (final date in activityDays) {
        batch.insert('activity_days', {
          'activity_date': date,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      }

      await batch.commit(noResult: true);

      Future<int> count(String sql, [List<Object?>? arguments]) async {
        return Sqflite.firstIntValue(await txn.rawQuery(sql, arguments)) ?? -1;
      }

      final plantedCount = await count(
        'SELECT COUNT(*) FROM learning_progress '
        'WHERE status = ?',
        ['planted'],
      );

      final repeatCount = await count(
        'SELECT COUNT(*) FROM learning_progress '
        'WHERE status = ?',
        ['repeat'],
      );

      final correctCount = await count(
        'SELECT COUNT(*) FROM learning_progress '
        'WHERE practiced_correctly = 1',
      );

      final savedCount = await count('SELECT COUNT(*) FROM saved_words');

      final migratedBalance = await count(
        'SELECT balance FROM leaf_balance WHERE id = 1',
      );

      final migratedScoredCount = await count(
        'SELECT COUNT(*) FROM scored_words',
      );

      final migratedActivityCount = await count(
        'SELECT COUNT(*) FROM activity_days',
      );

      final migratedPracticeCount = await count(
        'SELECT COUNT(*) FROM daily_practice',
      );

      if (plantedCount != planted.length ||
          repeatCount != repeat.length ||
          correctCount != correct.length ||
          savedCount != saved.length ||
          migratedBalance != safeBalance ||
          migratedScoredCount != scoredCount ||
          migratedActivityCount != activityDays.length ||
          migratedPracticeCount != (hasPracticeDate ? 1 : 0)) {
        throw StateError('User data migration validation failed.');
      }

      if (hasPracticeDate) {
        final practice = await txn.query(
          'daily_practice',
          where: 'activity_date = ?',
          whereArgs: [practiceDate],
          limit: 1,
        );

        if (practice.length != 1 ||
            practice.first['used_questions'] != safeUsed ||
            practice.first['bonus_questions'] != safeBonus) {
          throw StateError('Daily practice migration validation failed.');
        }
      }

      await txn.insert('app_metadata', {
        'key': _migrationKey,
        'value': 'completed',
      });
    });
  }
}
