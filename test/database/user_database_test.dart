import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';

void main() {
  late Database db;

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

  test('creates database schema version 3', () async {
    expect(await db.getVersion(), 3);
  });

  test('creates all required user tables', () async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );

    final tables = rows.map((row) => row['name']).toSet();

    expect(
      tables,
      containsAll([
        'learning_progress',
        'saved_words',
        'leaf_balance',
        'scored_words',
        'daily_practice',
        'activity_days',
        'app_metadata',
        'practice_submissions',
        'practice_redemptions',
        'streak_checkpoint',
      ]),
    );
  });

  test('initializes leaf balance to zero', () async {
    final rows = await db.query('leaf_balance');

    expect(rows.length, 1);
    expect(rows.single['id'], 1);
    expect(rows.single['balance'], 0);
  });

  test('initializes an empty streak checkpoint', () async {
    final rows = await db.query('streak_checkpoint');

    expect(rows.length, 1);
    expect(rows.single['last_activity_date'], isNull);
    expect(rows.single['consecutive_days'], 0);
  });

  test('passes SQLite integrity check', () async {
    final rows = await db.rawQuery('PRAGMA integrity_check');

    expect(rows.single.values.single, 'ok');
  });

  test('upgrades version 2 without losing user data', () async {
    final directory = await Directory.systemTemp.createTemp(
      'wordbloom_migration_',
    );

    final path = '${directory.path}/migration.db';

    Database? existing;
    Database? upgraded;

    try {
      final service = UserDatabaseService.forTesting(
        factory: databaseFactoryFfi,
        databasePath: path,
      );

      final oldDb = await service.database;
      existing = oldDb;

      await oldDb.insert('saved_words', {'word_id': 'saved_word'});

      await oldDb.insert('learning_progress', {
        'word_id': 'planted_word',
        'status': 'planted',
        'practiced_correctly': 1,
      });

      await oldDb.update('leaf_balance', {'balance': 42}, where: 'id = 1');

      await oldDb.insert('daily_practice', {
        'activity_date': '2026-12-24',
        'used_questions': 5,
        'bonus_questions': 5,
      });

      await oldDb.insert('activity_days', {'activity_date': '2026-12-24'});

      await oldDb.insert('scored_words', {
        'activity_date': '2026-12-24',
        'word_id': 'planted_word',
      });

      await oldDb.insert('practice_submissions', {
        'submission_id': 'existing_submission',
        'activity_date': '2026-12-24',
        'word_id': 'planted_word',
        'is_correct': 1,
        'newly_scored': 1,
        'leaf_delta': 1,
        'balance_after': 42,
        'used_questions_after': 5,
        'bonus_questions': 5,
      });

      await oldDb.insert('app_metadata', {
        'key': 'legacy_preferences_migration_v1',
        'value': 'completed',
      });

      await oldDb.update('streak_checkpoint', {
        'last_activity_date': '2026-06-23',
        'consecutive_days': 30,
      }, where: 'id = 1');

      // Reconstruct the version 2 schema.
      await oldDb.execute('DROP TABLE practice_redemptions');
      await oldDb.setVersion(2);

      final tables = [
        'saved_words',
        'learning_progress',
        'leaf_balance',
        'daily_practice',
        'activity_days',
        'scored_words',
        'practice_submissions',
        'app_metadata',
        'streak_checkpoint',
      ];

      final snapshots = <String, List<Map<String, Object?>>>{};

      for (final table in tables) {
        snapshots[table] = await oldDb.query(table);
      }

      expect(await oldDb.getVersion(), 2);

      await oldDb.close();
      existing = null;

      final upgradedService = UserDatabaseService.forTesting(
        factory: databaseFactoryFfi,
        databasePath: path,
      );

      final newDb = await upgradedService.database;
      upgraded = newDb;

      expect(await newDb.getVersion(), 3);

      for (final table in tables) {
        expect(
          await newDb.query(table),
          snapshots[table],
          reason: 'Migration changed existing data in $table',
        );
      }

      expect(await newDb.query('practice_redemptions'), isEmpty);

      final integrity = await newDb.rawQuery('PRAGMA integrity_check');

      expect(integrity.single.values.single, 'ok');
    } finally {
      await existing?.close();
      await upgraded?.close();
      await directory.delete(recursive: true);
    }
  });
}
