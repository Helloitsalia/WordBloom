import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/features/saved/saved_words_repository.dart';

void main() {
  late Database db;
  late SavedWordsRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    final service = UserDatabaseService.forTesting(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );

    db = await service.database;
    repository = SavedWordsRepository.forTesting(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('new user starts with no saved words', () async {
    expect(await repository.loadSavedIds(), isEmpty);
  });

  test('saves a word in SQLite', () async {
    final result = await repository.toggleSaved('word_a');

    expect(result, {'word_a'});
    expect(await repository.loadSavedIds(), {'word_a'});
    expect(await db.query('saved_words'), [
      {'word_id': 'word_a'},
    ]);
  });

  test('removes an existing saved word', () async {
    await repository.toggleSaved('word_a');

    final result = await repository.toggleSaved('word_a');

    expect(result, isEmpty);
    expect(await repository.loadSavedIds(), isEmpty);
  });

  test('multiple bookmarks remain independent', () async {
    await repository.toggleSaved('word_a');
    await repository.toggleSaved('word_b');
    await repository.toggleSaved('word_c');
    await repository.toggleSaved('word_b');

    expect(await repository.loadSavedIds(), {'word_a', 'word_c'});
  });

  test('rejects empty and whitespace-only IDs', () async {
    await expectLater(repository.toggleSaved(''), throwsArgumentError);

    await expectLater(repository.toggleSaved('   '), throwsArgumentError);

    expect(await repository.loadSavedIds(), isEmpty);
  });

  test('concurrent toggles do not create duplicate records', () async {
    await Future.wait(
      List.generate(5, (_) => repository.toggleSaved('word_a')),
    );

    expect(await repository.loadSavedIds(), {'word_a'});
    expect((await db.query('saved_words')).length, 1);
  });

  test('failed transaction preserves existing bookmarks', () async {
    await repository.toggleSaved('word_a');

    await db.execute("""
      CREATE TRIGGER reject_bookmark
      BEFORE INSERT ON saved_words
      BEGIN
        SELECT RAISE(ABORT, 'Simulated bookmark failure');
      END
    """);

    await expectLater(
      repository.toggleSaved('word_b'),
      throwsA(isA<DatabaseException>()),
    );

    expect(await repository.loadSavedIds(), {'word_a'});

    await db.execute('DROP TRIGGER reject_bookmark');

    expect(await repository.toggleSaved('word_b'), {'word_a', 'word_b'});
  });

  test('bookmarks do not modify learning or practice data', () async {
    await db.insert('learning_progress', {
      'word_id': 'word_a',
      'status': 'planted',
      'practiced_correctly': 1,
    });

    await db.insert('learning_progress', {
      'word_id': 'word_b',
      'status': 'repeat',
      'practiced_correctly': 0,
    });

    await db.update('leaf_balance', {'balance': 25}, where: 'id = 1');

    final tables = [
      'learning_progress',
      'leaf_balance',
      'daily_practice',
      'scored_words',
      'activity_days',
      'practice_submissions',
      'practice_redemptions',
      'streak_checkpoint',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    await repository.toggleSaved('word_a');
    await repository.toggleSaved('word_b');
    await repository.toggleSaved('word_a');

    for (final table in tables) {
      expect(
        await db.query(table),
        snapshots[table],
        reason: 'Bookmark operation modified $table',
      );
    }

    expect(await repository.loadSavedIds(), {'word_b'});
  });

  test('bookmarks survive database reopening', () async {
    final directory = await Directory.systemTemp.createTemp('wordbloom_saved_');

    final path = '${directory.path}/saved_test.db';

    Database? openedDatabase;

    try {
      final firstService = UserDatabaseService.forTesting(
        factory: databaseFactoryFfi,
        databasePath: path,
      );

      final firstDb = await firstService.database;
      openedDatabase = firstDb;

      final firstRepository = SavedWordsRepository.forTesting(
        database: firstDb,
      );

      await firstRepository.toggleSaved('word_a');
      await firstRepository.toggleSaved('word_b');

      await firstDb.close();
      openedDatabase = null;

      final secondService = UserDatabaseService.forTesting(
        factory: databaseFactoryFfi,
        databasePath: path,
      );

      final secondDb = await secondService.database;
      openedDatabase = secondDb;

      final secondRepository = SavedWordsRepository.forTesting(
        database: secondDb,
      );

      expect(await secondRepository.loadSavedIds(), {'word_a', 'word_b'});

      final integrity = await secondDb.rawQuery('PRAGMA integrity_check');

      expect(integrity.single.values.single, 'ok');
    } finally {
      await openedDatabase?.close();
      await directory.delete(recursive: true);
    }
  });
}
