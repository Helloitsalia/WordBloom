import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/data/services/user_data_migration_service.dart';

void main() {
  late Database db;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    final service = UserDatabaseService.forTesting(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );

    db = await service.database;
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> migrate() async {
    await UserDataMigrationService.migrate(database: db);
  }

  void seedLegacyData() {
    SharedPreferences.setMockInitialValues({
      'wordbloom_planted_words': <String>['word_a'],
      'wordbloom_repeat_words': <String>['word_b'],
      'wordbloom_correctly_practiced_words': <String>[
        'word_a',
        'word_b',
        'word_c',
      ],
      'wordbloom_saved_word_ids': <String>['word_a', 'word_d'],
      'wordbloom_leaf_balance': 12,
      'wordbloom_scored_questions': <String>[
        '2026-12-20:word_a',
        '2026-12-21:word_b',
      ],
      'wordbloom_activity_days': <String>['2026-12-19', '2026-12-20'],
      'wordbloom_practice_date': '2026-12-22',
      'wordbloom_practice_used': 3,
      'wordbloom_practice_bonus': 5,
    });
  }

  Future<int> balance() async {
    return (await db.query('leaf_balance')).single['balance'] as int;
  }

  Future<bool> migrationCompleted() async {
    final rows = await db.query(
      'app_metadata',
      where: 'key = ?',
      whereArgs: ['legacy_preferences_migration_v1'],
    );

    return rows.length == 1 && rows.single['value'] == 'completed';
  }

  test('initializes a new user without legacy data', () async {
    await migrate();

    expect(await migrationCompleted(), isTrue);
    expect(await balance(), 0);
    expect(await db.query('learning_progress'), isEmpty);
    expect(await db.query('saved_words'), isEmpty);
    expect(await db.query('daily_practice'), isEmpty);
    expect(await db.query('activity_days'), isEmpty);
  });

  test('migrates all legacy user records accurately', () async {
    seedLegacyData();

    await migrate();

    final learning = await db.query('learning_progress', orderBy: 'word_id');

    expect(learning, [
      {'word_id': 'word_a', 'status': 'planted', 'practiced_correctly': 1},
      {'word_id': 'word_b', 'status': 'repeat', 'practiced_correctly': 1},
      {'word_id': 'word_c', 'status': 'unlearned', 'practiced_correctly': 1},
    ]);

    final saved = await db.query('saved_words');

    expect(saved.map((row) => row['word_id']).toSet(), {'word_a', 'word_d'});

    expect(await balance(), 12);

    final scored = await db.query('scored_words', orderBy: 'activity_date');

    expect(scored, [
      {'activity_date': '2026-12-20', 'word_id': 'word_a'},
      {'activity_date': '2026-12-21', 'word_id': 'word_b'},
    ]);

    final activity = await db.query('activity_days');

    expect(activity.map((row) => row['activity_date']).toSet(), {
      '2026-12-19',
      '2026-12-20',
      '2026-12-21',
      '2026-12-22',
    });

    final practice = (await db.query('daily_practice')).single;

    expect(practice['activity_date'], '2026-12-22');
    expect(practice['used_questions'], 3);
    expect(practice['bonus_questions'], 5);
    expect(await migrationCompleted(), isTrue);
  });

  test('migration is idempotent', () async {
    seedLegacyData();

    await migrate();

    final tables = [
      'learning_progress',
      'saved_words',
      'leaf_balance',
      'scored_words',
      'daily_practice',
      'activity_days',
      'app_metadata',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    await migrate();

    for (final table in tables) {
      expect(await db.query(table), snapshots[table]);
    }
  });

  test('does not overwrite progress after migration', () async {
    seedLegacyData();

    await migrate();

    await db.update('leaf_balance', {'balance': 50}, where: 'id = 1');

    await db.insert('saved_words', {'word_id': 'new_saved_word'});

    await db.update(
      'learning_progress',
      {'status': 'planted'},
      where: 'word_id = ?',
      whereArgs: ['word_b'],
    );

    await migrate();

    expect(await balance(), 50);

    final saved = await db.query('saved_words');
    expect(saved.length, 3);

    final learning = await db.query(
      'learning_progress',
      where: 'word_id = ?',
      whereArgs: ['word_b'],
    );

    expect(learning.single['status'], 'planted');
  });

  test('removes duplicates and resolves learning overlap', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_planted_words': <String>['word_a', 'word_a'],
      'wordbloom_repeat_words': <String>['word_a', 'word_b'],
      'wordbloom_correctly_practiced_words': <String>['word_a'],
      'wordbloom_saved_word_ids': <String>['word_a', 'word_a'],
      'wordbloom_scored_questions': <String>[
        '2026-12-22:word_a',
        '2026-12-22:word_a',
      ],
    });

    await migrate();

    final learning = await db.query('learning_progress', orderBy: 'word_id');

    expect(learning.length, 2);
    expect(learning.first['status'], 'planted');
    expect(learning.last['status'], 'repeat');

    expect((await db.query('saved_words')).length, 1);
    expect((await db.query('scored_words')).length, 1);
    expect((await db.query('activity_days')).length, 1);
  });

  test('ignores malformed historical dates and scoring entries', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_activity_days': <String>[
        'invalid',
        '2026-02-30',
        '2026-12-20',
      ],
      'wordbloom_scored_questions': <String>[
        'invalid',
        '2026-02-30:word_a',
        '2026-12-22:',
        '2026-12-21:word_b',
      ],
      'wordbloom_practice_date': 'invalid',
      'wordbloom_practice_used': 3,
    });

    await migrate();

    expect((await db.query('scored_words')).length, 1);
    expect((await db.query('activity_days')).length, 2);
    expect(await db.query('daily_practice'), isEmpty);
    expect(await migrationCompleted(), isTrue);
  });

  test('clamps negative legacy counters to zero', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_leaf_balance': -10,
      'wordbloom_practice_date': '2026-12-22',
      'wordbloom_practice_used': -3,
      'wordbloom_practice_bonus': -5,
    });

    await migrate();

    expect(await balance(), 0);

    final practice = (await db.query('daily_practice')).single;

    expect(practice['used_questions'], 0);
    expect(practice['bonus_questions'], 0);
    expect(await db.query('activity_days'), isEmpty);
  });

  test('preserves original legacy preferences', () async {
    seedLegacyData();

    final prefs = await SharedPreferences.getInstance();

    await migrate();

    await prefs.reload();

    expect(prefs.getInt('wordbloom_leaf_balance'), 12);
    expect(prefs.getStringList('wordbloom_planted_words'), ['word_a']);
    expect(prefs.getInt('wordbloom_practice_used'), 3);
  });

  test('rolls back failed migration and allows safe retry', () async {
    seedLegacyData();

    await db.execute('''
      CREATE TRIGGER force_migration_failure
      BEFORE INSERT ON app_metadata
      BEGIN
        SELECT RAISE(ABORT, 'Simulated migration failure');
      END
    ''');

    await expectLater(migrate(), throwsA(isA<DatabaseException>()));

    for (final table in [
      'learning_progress',
      'saved_words',
      'scored_words',
      'daily_practice',
      'activity_days',
      'app_metadata',
    ]) {
      expect(
        await db.query(table),
        isEmpty,
        reason: 'Rollback failed for $table',
      );
    }

    expect(await balance(), 0);
    expect(await migrationCompleted(), isFalse);

    await db.execute('DROP TRIGGER force_migration_failure');

    await migrate();

    expect(await migrationCompleted(), isTrue);
    expect(await balance(), 12);
    expect((await db.query('saved_words')).length, 2);
    expect((await db.query('learning_progress')).length, 3);
  });

  test('filters blank learning and saved word IDs', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_planted_words': <String>['', ' ', 'word_a'],
      'wordbloom_repeat_words': <String>['', '\t', 'word_b'],
      'wordbloom_correctly_practiced_words': <String>['', '  ', 'word_a'],
      'wordbloom_saved_word_ids': <String>['', '\n', 'word_c'],
    });

    await migrate();

    final learning = await db.query('learning_progress', orderBy: 'word_id');

    expect(learning, [
      {'word_id': 'word_a', 'status': 'planted', 'practiced_correctly': 1},
      {'word_id': 'word_b', 'status': 'repeat', 'practiced_correctly': 0},
    ]);

    final saved = await db.query('saved_words');

    expect(saved.single['word_id'], 'word_c');
    expect(await migrationCompleted(), isTrue);
  });

  test('filters whitespace-only scoring IDs', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_scored_questions': <String>[
        '2026-12-20: ',
        '2026-12-21:\t',
        '2026-12-22:word_a',
      ],
    });

    await migrate();

    expect(await db.query('scored_words'), [
      {'activity_date': '2026-12-22', 'word_id': 'word_a'},
    ]);

    expect(await db.query('activity_days'), [
      {'activity_date': '2026-12-22'},
    ]);
  });

  test('preserves nonblank word IDs exactly', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_saved_word_ids': <String>[
        'wb_c1_0022',
        'wb_ox_02552',
        'Word_C',
      ],
    });

    await migrate();

    final saved = await db.query('saved_words');

    expect(saved.map((row) => row['word_id']).toSet(), {
      'wb_c1_0022',
      'wb_ox_02552',
      'Word_C',
    });
  });

  test('rejects incorrectly typed list preferences', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_saved_word_ids': 'invalid_list',
      'wordbloom_leaf_balance': 12,
    });

    await expectLater(migrate(), throwsA(isA<StateError>()));

    expect(await migrationCompleted(), isFalse);
    expect(await db.query('saved_words'), isEmpty);
    expect(await balance(), 0);

    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('wordbloom_saved_word_ids'), 'invalid_list');

    expect(prefs.getInt('wordbloom_leaf_balance'), 12);
  });

  test('rejects incorrectly typed integer preferences', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_leaf_balance': '12',
      'wordbloom_saved_word_ids': <String>['word_a'],
    });

    await expectLater(migrate(), throwsA(isA<StateError>()));

    expect(await migrationCompleted(), isFalse);
    expect(await db.query('saved_words'), isEmpty);
    expect(await balance(), 0);
  });

  test('rejects incorrectly typed date preferences', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_practice_date': 20261222,
      'wordbloom_practice_used': 3,
    });

    await expectLater(migrate(), throwsA(isA<StateError>()));

    expect(await migrationCompleted(), isFalse);
    expect(await db.query('daily_practice'), isEmpty);
  });

  test('rejects invalid migration marker and allows safe retry', () async {
    seedLegacyData();

    await db.insert('app_metadata', {
      'key': 'legacy_preferences_migration_v1',
      'value': 'incomplete',
    });

    await expectLater(migrate(), throwsA(isA<StateError>()));

    expect(await migrationCompleted(), isFalse);
    expect(await balance(), 0);
    expect(await db.query('learning_progress'), isEmpty);

    await db.delete(
      'app_metadata',
      where: 'key = ?',
      whereArgs: ['legacy_preferences_migration_v1'],
    );

    await migrate();

    expect(await migrationCompleted(), isTrue);
    expect(await balance(), 12);
    expect((await db.query('saved_words')).length, 2);
    expect((await db.query('learning_progress')).length, 3);
  });
}
