import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';

class StreakSnapshot {
  StreakSnapshot({
    required this.currentStreak,
    required this.practicedToday,
    required List<bool> weeklyActivity,
  }) : weeklyActivity = List<bool>.unmodifiable(weeklyActivity);

  final int currentStreak;
  final bool practicedToday;
  final List<bool> weeklyActivity;
}

class StreakRepository {
  StreakRepository._([this._database]);

  factory StreakRepository.forTesting({required Database database}) {
    return StreakRepository._(database);
  }

  final Database? _database;

  static final StreakRepository instance = StreakRepository._();

  static DateTime _calendarDay(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  static String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<StreakSnapshot> load({DateTime? date}) async {
    final today = _calendarDay(date ?? DateTime.now());
    final todayKey = _dateKey(today);

    final yesterday = today.subtract(const Duration(days: 1));

    final db = _database ?? await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      final rows = await txn.query(
        'activity_days',
        columns: ['activity_date'],
        where: 'activity_date <= ?',
        whereArgs: [todayKey],
      );

      final activityDays = rows
          .map((row) => row['activity_date'] as String)
          .toSet();

      final checkpoints = await txn.query(
        'streak_checkpoint',
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );

      if (checkpoints.length != 1) {
        throw StateError('Streak checkpoint is missing.');
      }

      final checkpoint = checkpoints.first;

      final checkpointDate = checkpoint['last_activity_date'] as String?;

      final checkpointDays = checkpoint['consecutive_days'] as int;

      final practicedToday = activityDays.contains(todayKey);

      var cursor = practicedToday ? today : yesterday;
      var streak = 0;

      // Count consecutive retained activity days.
      while (activityDays.contains(_dateKey(cursor))) {
        streak++;

        cursor = cursor.subtract(const Duration(days: 1));
      }

      // Extend the streak only when the archived
      // checkpoint connects directly to retained history.
      if (checkpointDate != null && checkpointDate == _dateKey(cursor)) {
        streak += checkpointDays;
      }

      // Monday through Sunday, matching the existing widget.
      final monday = today.subtract(
        Duration(days: today.weekday - DateTime.monday),
      );

      final weeklyActivity = List<bool>.generate(7, (index) {
        final day = monday.add(Duration(days: index));

        return !day.isAfter(today) && activityDays.contains(_dateKey(day));
      });

      return StreakSnapshot(
        currentStreak: streak,
        practicedToday: practicedToday,
        weeklyActivity: weeklyActivity,
      );
    });
  }
}
