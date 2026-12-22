import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/data/services/user_data_maintenance_service.dart';
import 'package:wordbloom/features/practice/streak_repository.dart';

void main() {
  late Database db;
  late StreakRepository repository;

  final today = DateTime.utc(2026, 12, 22);

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    final service = UserDatabaseService.forTesting(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );

    db = await service.database;
    repository = StreakRepository.forTesting(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> addActivity(DateTime date) async {
    await db.insert('activity_days', {
      'activity_date': date.toIso8601String().substring(0, 10),
    });
  }

  test('returns zero streak for a new user', () async {
    final result = await repository.load(date: today);

    expect(result.currentStreak, 0);
    expect(result.practicedToday, isFalse);
    expect(result.weeklyActivity, List.filled(7, false));
  });

  test('counts consecutive activity including today', () async {
    for (var i = 0; i < 3; i++) {
      await addActivity(today.subtract(Duration(days: i)));
    }

    final result = await repository.load(date: today);

    expect(result.currentStreak, 3);
    expect(result.practicedToday, isTrue);
  });

  test('preserves streak when today is not completed yet', () async {
    await addActivity(today.subtract(const Duration(days: 1)));
    await addActivity(today.subtract(const Duration(days: 2)));

    final result = await repository.load(date: today);

    expect(result.currentStreak, 2);
    expect(result.practicedToday, isFalse);
  });

  test('resets streak after a missed day', () async {
    await addActivity(today.subtract(const Duration(days: 2)));

    final result = await repository.load(date: today);

    expect(result.currentStreak, 0);
  });

  test('preserves a 250-day streak after retention cleanup', () async {
    await db.insert('app_metadata', {
      'key': 'legacy_preferences_migration_v1',
      'value': 'completed',
    });

    for (var i = 0; i < 250; i++) {
      await addActivity(today.subtract(Duration(days: i)));
    }

    final before = await repository.load(date: today);

    expect(before.currentStreak, 250);

    await UserDataMaintenanceService.run(date: today, database: db);

    final retained = await db.query('activity_days');
    expect(retained.length, lessThan(250));

    final after = await repository.load(date: today);

    expect(after.currentStreak, 250);
    expect(after.practicedToday, isTrue);
    expect(after.weeklyActivity, before.weeklyActivity);

    final tomorrow = today.add(const Duration(days: 1));

    await addActivity(tomorrow);

    await UserDataMaintenanceService.run(date: tomorrow, database: db);

    final nextDay = await repository.load(date: tomorrow);

    expect(nextDay.currentStreak, 251);
  });

  test('does not connect an unrelated archived streak', () async {
    await db.update('streak_checkpoint', {
      'last_activity_date': '2026-06-21',
      'consecutive_days': 100,
    }, where: 'id = 1');

    await addActivity(today);

    final result = await repository.load(date: today);

    expect(result.currentStreak, 1);
  });

  test('weekly activity follows Monday through Sunday', () async {
    await addActivity(today);
    await addActivity(today.subtract(const Duration(days: 1)));

    final result = await repository.load(date: today);

    expect(result.weeklyActivity, [
      true,
      true,
      false,
      false,
      false,
      false,
      false,
    ]);
  });
}
