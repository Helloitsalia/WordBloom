import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/data/services/user_data_maintenance_service.dart';

void main() {
  late Database db;

  final today = DateTime(2026, 12, 22);

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    final service = UserDatabaseService.forTesting(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );

    db = await service.database;
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> completeMigration() async {
    await db.insert('app_metadata', {
      'key': 'legacy_preferences_migration_v1',
      'value': 'completed',
    });
  }

  Future<void> seedHistory() async {
    for (final date in [
      '2026-06-20',
      '2026-06-21',
      '2026-06-22',
      '2026-12-22',
    ]) {
      await db.insert('activity_days', {'activity_date': date});

      await db.insert('scored_words', {
        'activity_date': date,
        'word_id': 'test_word',
      });

      await db.insert('daily_practice', {
        'activity_date': date,
        'used_questions': 1,
        'bonus_questions': 0,
      });

      await db.insert('practice_redemptions', {
        'redemption_id': 'redemption_$date',
        'activity_date': date,
        'leaves_spent': 5,
        'questions_granted': 10,
        'balance_after': 15,
        'used_questions_after': 20,
        'bonus_questions_after': 10,
      });

      await db.insert('practice_submissions', {
        'submission_id': 'submission_$date',
        'activity_date': date,
        'word_id': 'test_word',
        'is_correct': 1,
        'newly_scored': 1,
        'leaf_delta': 1,
        'balance_after': 1,
        'used_questions_after': 1,
        'bonus_questions': 0,
      });
    }
  }

  Future<void> runMaintenance() async {
    await UserDataMaintenanceService.run(date: today, database: db);
  }

  test('does not prune before migration completes', () async {
    await seedHistory();

    await runMaintenance();

    expect((await db.query('activity_days')).length, 4);
    expect((await db.query('scored_words')).length, 4);
    expect((await db.query('daily_practice')).length, 4);
    expect((await db.query('practice_submissions')).length, 4);
    expect((await db.query('practice_redemptions')).length, 4);
  });

  test('removes expired history and preserves cutoff date', () async {
    await completeMigration();
    await seedHistory();

    await runMaintenance();

    for (final table in [
      'activity_days',
      'scored_words',
      'daily_practice',
      'practice_submissions',
      'practice_redemptions',
    ]) {
      final rows = await db.query(table, orderBy: 'activity_date ASC');

      expect(rows.map((row) => row['activity_date']).toList(), [
        '2026-06-22',
        '2026-12-22',
      ], reason: 'Incorrect retention in $table');
    }
  });

  test('preserves permanent user data', () async {
    await completeMigration();
    await seedHistory();

    await db.insert('saved_words', {'word_id': 'saved_word'});

    await db.insert('learning_progress', {
      'word_id': 'planted_word',
      'status': 'planted',
      'practiced_correctly': 1,
    });

    await db.insert('learning_progress', {
      'word_id': 'repeat_word',
      'status': 'repeat',
      'practiced_correctly': 0,
    });

    await db.update('leaf_balance', {'balance': 42}, where: 'id = 1');

    final savedBefore = await db.query('saved_words');
    final learningBefore = await db.query('learning_progress');
    final balanceBefore = await db.query('leaf_balance');

    await runMaintenance();

    expect(await db.query('saved_words'), savedBefore);
    expect(await db.query('learning_progress'), learningBefore);
    expect(await db.query('leaf_balance'), balanceBefore);
  });

  test('preserves expired consecutive days in checkpoint', () async {
    await completeMigration();
    await seedHistory();

    await runMaintenance();

    final checkpoint = (await db.query('streak_checkpoint')).single;

    expect(checkpoint['last_activity_date'], '2026-06-21');
    expect(checkpoint['consecutive_days'], 2);
  });

  test('maintenance is idempotent on the same day', () async {
    await completeMigration();
    await seedHistory();

    await runMaintenance();

    final tables = [
      'activity_days',
      'scored_words',
      'daily_practice',
      'practice_submissions',
      'practice_redemptions',
      'streak_checkpoint',
      'app_metadata',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    await runMaintenance();

    for (final table in tables) {
      expect(await db.query(table), snapshots[table]);
    }
  });

  test('rolls back all changes when maintenance fails', () async {
    await completeMigration();
    await seedHistory();

    final tables = [
      'activity_days',
      'scored_words',
      'daily_practice',
      'practice_submissions',
      'practice_redemptions',
      'streak_checkpoint',
      'app_metadata',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    await db.execute('''
      CREATE TRIGGER force_maintenance_failure
      BEFORE DELETE ON activity_days
      BEGIN
        SELECT RAISE(ABORT, 'Simulated maintenance failure');
      END
    ''');

    await expectLater(runMaintenance(), throwsA(isA<DatabaseException>()));

    for (final table in tables) {
      expect(
        await db.query(table),
        snapshots[table],
        reason: 'Rollback failed for $table',
      );
    }

    await db.execute('DROP TRIGGER force_maintenance_failure');

    await runMaintenance();

    expect((await db.query('activity_days')).length, 2);
  });

  test('prunes newly expired history on the following day', () async {
    await completeMigration();
    await seedHistory();

    await runMaintenance();

    await UserDataMaintenanceService.run(
      date: DateTime(2026, 12, 23),
      database: db,
    );

    for (final table in [
      'activity_days',
      'scored_words',
      'daily_practice',
      'practice_submissions',
      'practice_redemptions',
    ]) {
      final rows = await db.query(table);

      expect(rows.length, 1);
      expect(rows.single['activity_date'], '2026-12-22');
    }

    final checkpoint = (await db.query('streak_checkpoint')).single;

    expect(checkpoint['last_activity_date'], '2026-06-22');
    expect(checkpoint['consecutive_days'], 3);
  });

  test('resets checkpoint streak when expired activity has a gap', () async {
    await completeMigration();
    await seedHistory();

    await db.insert('activity_days', {'activity_date': '2026-06-18'});

    await runMaintenance();

    final checkpoint = (await db.query('streak_checkpoint')).single;

    expect(checkpoint['last_activity_date'], '2026-06-21');
    expect(checkpoint['consecutive_days'], 2);
  });
}
