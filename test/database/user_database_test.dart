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

  test('creates database schema version 2', () async {
    expect(await db.getVersion(), 2);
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
}
