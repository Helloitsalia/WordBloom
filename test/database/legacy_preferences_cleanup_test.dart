import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/data/services/user_data_migration_service.dart';
import 'package:wordbloom/data/services/legacy_preferences_cleanup_service.dart';

void main() {
  late Database db;

  const legacyKeys = [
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

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_planted_words': <String>['word_a'],
      'wordbloom_repeat_words': <String>['word_b'],
      'wordbloom_correctly_practiced_words': <String>['word_a'],
      'wordbloom_saved_word_ids': <String>['word_a'],
      'wordbloom_leaf_balance': 10,
      'wordbloom_scored_questions': <String>[
        '2026-12-22:word_a',
      ],
      'wordbloom_activity_days': <String>['2026-12-22'],
      'wordbloom_practice_date': '2026-12-22',
      'wordbloom_practice_used': 1,
      'wordbloom_practice_bonus': 0,
      'test_collection': 'literary',
      'test_widget_theme': 'flower_field',
      'test_onboarding': true,
      'test_other_setting': 42,
    });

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

  Future<void> cleanup() async {
    await LegacyPreferencesCleanupService.run(database: db);
  }

  test('does not remove preferences before migration', () async {
    await cleanup();

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    for (final key in legacyKeys) {
      expect(prefs.containsKey(key), isTrue);
    }
  });

  test('requires a completed migration marker', () async {
    await db.insert('app_metadata', {
      'key': 'legacy_preferences_migration_v1',
      'value': 'incomplete',
    });

    await cleanup();

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    for (final key in legacyKeys) {
      expect(prefs.containsKey(key), isTrue);
    }
  });

  test('removes all ten obsolete preferences after migration', () async {
    await migrate();
    await cleanup();

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    for (final key in legacyKeys) {
      expect(
        prefs.containsKey(key),
        isFalse,
        reason: 'Legacy preference still exists: $key',
      );
    }
  });

  test('preserves unrelated application preferences', () async {
    await migrate();
    await cleanup();

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    expect(prefs.getString('test_collection'), 'literary');
    expect(prefs.getString('test_widget_theme'), 'flower_field');
    expect(prefs.getBool('test_onboarding'), isTrue);
    expect(prefs.getInt('test_other_setting'), 42);
  });

  test('preserves every SQLite user record', () async {
    await migrate();

    final tables = [
      'learning_progress',
      'saved_words',
      'leaf_balance',
      'scored_words',
      'daily_practice',
      'activity_days',
      'practice_submissions',
      'streak_checkpoint',
      'app_metadata',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    await cleanup();

    for (final table in tables) {
      expect(
        await db.query(table),
        snapshots[table],
        reason: 'Cleanup modified SQLite table: $table',
      );
    }
  });

  test('repeated cleanup is safe', () async {
    await migrate();

    await cleanup();
    await cleanup();
    await cleanup();

    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    expect(legacyKeys.any(prefs.containsKey), isFalse);
    expect(prefs.getInt('test_other_setting'), 42);
  });

  test('cleanup resumes after partial removal', () async {
    await migrate();

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('wordbloom_planted_words');
    await prefs.remove('wordbloom_leaf_balance');

    await cleanup();

    await prefs.reload();

    expect(legacyKeys.any(prefs.containsKey), isFalse);
    expect(prefs.getInt('test_other_setting'), 42);
  });

  test('migration remains safe after legacy cleanup', () async {
    await migrate();
    await cleanup();

    await migrate();

    final balance = (await db.query('leaf_balance')).single;
    final saved = await db.query('saved_words');
    final learning = await db.query('learning_progress');

    expect(balance['balance'], 10);
    expect(saved.length, 1);
    expect(learning.length, 2);
  });
}
