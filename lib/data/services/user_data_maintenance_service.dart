import 'package:sqflite/sqflite.dart';

import 'user_database_service.dart';

class UserDataMaintenanceService {
  static const int retentionMonths = 6;

  static const String _migrationKey = 'legacy_preferences_migration_v1';

  static const String _maintenanceKey = 'last_user_data_maintenance_date';

  static String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static DateTime _calendarDay(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  static DateTime retentionCutoff(DateTime date) {
    final targetMonth = DateTime.utc(
      date.year,
      date.month - retentionMonths,
      1,
    );

    final lastDayOfMonth = DateTime.utc(
      targetMonth.year,
      targetMonth.month + 1,
      0,
    ).day;

    final day = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;

    return DateTime.utc(targetMonth.year, targetMonth.month, day);
  }

  static Future<void> run({DateTime? date, Database? database}) async {
    final today = _calendarDay(date ?? DateTime.now());
    final todayKey = _dateKey(today);

    final cutoff = retentionCutoff(today);
    final cutoffKey = _dateKey(cutoff);

    final db = database ?? await UserDatabaseService.instance.database;

    await db.transaction((txn) async {
      // Never prune data before legacy migration succeeds.
      final migration = await txn.query(
        'app_metadata',
        where: 'key = ? AND value = ?',
        whereArgs: [_migrationKey, 'completed'],
        limit: 1,
      );

      if (migration.isEmpty) {
        return;
      }

      final maintenance = await txn.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: [_maintenanceKey],
        limit: 1,
      );

      if (maintenance.isNotEmpty && maintenance.first['value'] == todayKey) {
        return;
      }

      // Preserve historical streak continuity before pruning.
      await _preserveStreakCheckpoint(txn, cutoffKey);

      await txn.delete(
        'scored_words',
        where: 'activity_date < ?',
        whereArgs: [cutoffKey],
      );

      await txn.delete(
        'daily_practice',
        where: 'activity_date < ?',
        whereArgs: [cutoffKey],
      );

      await txn.delete(
        'practice_submissions',
        where: 'activity_date < ?',
        whereArgs: [cutoffKey],
      );

      await txn.delete(
        'practice_redemptions',
        where: 'activity_date < ?',
        whereArgs: [cutoffKey],
      );

      await txn.delete(
        'activity_days',
        where: 'activity_date < ?',
        whereArgs: [cutoffKey],
      );

      await txn.insert('app_metadata', {
        'key': _maintenanceKey,
        'value': todayKey,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  static Future<void> _preserveStreakCheckpoint(
    DatabaseExecutor executor,
    String cutoffKey,
  ) async {
    final checkpointRows = await executor.query(
      'streak_checkpoint',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (checkpointRows.length != 1) {
      throw StateError('Streak checkpoint is missing.');
    }

    final checkpoint = checkpointRows.first;

    String? lastActivityDate = checkpoint['last_activity_date'] as String?;

    var consecutiveDays = checkpoint['consecutive_days'] as int;

    final expiredDays = await executor.query(
      'activity_days',
      columns: ['activity_date'],
      where: 'activity_date < ?',
      whereArgs: [cutoffKey],
      orderBy: 'activity_date ASC',
    );

    for (final row in expiredDays) {
      final activityDate = row['activity_date'] as String;

      // Avoid counting previously archived days twice.
      if (lastActivityDate != null &&
          activityDate.compareTo(lastActivityDate) <= 0) {
        continue;
      }

      if (lastActivityDate == null) {
        consecutiveDays = 1;
      } else {
        final previous = DateTime.parse('${lastActivityDate}T00:00:00Z');

        final current = DateTime.parse('${activityDate}T00:00:00Z');

        final difference = current.difference(previous).inDays;

        consecutiveDays = difference == 1 ? consecutiveDays + 1 : 1;
      }

      lastActivityDate = activityDate;
    }

    await executor.update(
      'streak_checkpoint',
      {
        'last_activity_date': lastActivityDate,
        'consecutive_days': consecutiveDays,
      },
      where: 'id = ?',
      whereArgs: [1],
    );
  }
}
