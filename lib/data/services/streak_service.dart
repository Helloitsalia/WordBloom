import 'package:shared_preferences/shared_preferences.dart';

class StreakService {
  static const String _activityKey = 'wordbloom_activity_days';
  static const String _legacyScoredKey = 'wordbloom_scored_questions';

  static DateTime _calendarDay(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  static String _dateKey(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static Future<Set<String>> _loadActivityDays() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final days = <String>{...prefs.getStringList(_activityKey) ?? []};

    // Recover available activity from existing LeafPoints history.
    final scoredQuestions = prefs.getStringList(_legacyScoredKey) ?? [];

    for (final question in scoredQuestions) {
      final date = question.split(':').first;

      if (DateTime.tryParse(date) != null) {
        days.add(date);
      }
    }

    // Recover the latest saved practice day.
    final practiceDate = prefs.getString('wordbloom_practice_date');

    final practiceUsed = prefs.getInt('wordbloom_practice_used') ?? 0;

    if (practiceDate != null &&
        DateTime.tryParse(practiceDate) != null &&
        practiceUsed > 0) {
      days.add(practiceDate);
    }

    return days;
  }

  static Future<void> recordActivity({DateTime? date}) async {
    final prefs = await SharedPreferences.getInstance();
    final days = await _loadActivityDays();

    days.add(_dateKey(date ?? DateTime.now()));

    final saved = await prefs.setStringList(
      _activityKey,
      days.toList()..sort(),
    );

    if (!saved) {
      throw StateError('Could not save streak activity.');
    }
  }

  static Future<int> currentStreak({DateTime? date}) async {
    final days = await _loadActivityDays();

    var cursor = _calendarDay(date ?? DateTime.now());

    // Preserve yesterday's streak until today has ended.
    if (!days.contains(_dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    int streak = 0;

    while (days.contains(_dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streak;
  }

  static Future<bool> practicedToday({DateTime? date}) async {
    final days = await _loadActivityDays();

    return days.contains(_dateKey(date ?? DateTime.now()));
  }

  static Future<List<bool>> weeklyActivity({DateTime? date}) async {
    final days = await _loadActivityDays();

    final today = _calendarDay(date ?? DateTime.now());

    final monday = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );

    return List.generate(7, (index) {
      final day = monday.add(Duration(days: index));

      return !day.isAfter(today) && days.contains(_dateKey(day));
    });
  }
}
