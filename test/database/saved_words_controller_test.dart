import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/features/saved/saved_words_controller.dart';
import 'package:wordbloom/features/saved/saved_words_repository.dart';

void main() {
  late Database db;
  late SavedWordsRepository repository;
  late SavedWordsController controller;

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

    controller = SavedWordsController.forTesting(repository: repository);
  });

  tearDown(() async {
    controller.dispose();
    await db.close();
  });

  test('initial controller state is empty and unloaded', () {
    expect(controller.isLoaded, isFalse);
    expect(controller.savedCount, 0);
    expect(controller.savedIds, isEmpty);
    expect(controller.isSaved('word_a'), isFalse);
    expect(controller.isPending('word_a'), isFalse);
  });

  test('loads existing bookmarks from SQLite', () async {
    await repository.toggleSaved('word_a');
    await repository.toggleSaved('word_b');

    await controller.loadSavedWords();

    expect(controller.isLoaded, isTrue);
    expect(controller.savedCount, 2);
    expect(controller.savedIds, {'word_a', 'word_b'});
  });

  test('concurrent initial loads share the same operation', () async {
    await repository.toggleSaved('word_a');

    var notifications = 0;

    controller.addListener(() {
      notifications++;
    });

    await Future.wait(List.generate(5, (_) => controller.loadSavedWords()));

    expect(controller.isLoaded, isTrue);
    expect(controller.savedIds, {'word_a'});
    expect(notifications, 1);
  });

  test('successful save updates state and notifies listeners', () async {
    await controller.loadSavedWords();

    var notifications = 0;

    controller.addListener(() {
      notifications++;
    });

    final result = await controller.toggleSaved('word_a');

    expect(result, SavedWordOperationResult.success);
    expect(controller.isSaved('word_a'), isTrue);
    expect(controller.savedCount, 1);
    expect(controller.isPending('word_a'), isFalse);
    expect(notifications, greaterThan(0));
    expect(await repository.loadSavedIds(), {'word_a'});
  });

  test('successful removal updates state and SQLite', () async {
    await controller.toggleSaved('word_a');

    final result = await controller.toggleSaved('word_a');

    expect(result, SavedWordOperationResult.success);
    expect(controller.isSaved('word_a'), isFalse);
    expect(controller.savedCount, 0);
    expect(await repository.loadSavedIds(), isEmpty);
  });

  test('saved ID snapshots cannot be modified externally', () async {
    await controller.toggleSaved('word_a');

    final snapshot = controller.savedIds;

    expect(() => snapshot.add('word_b'), throwsUnsupportedError);

    await controller.toggleSaved('word_b');

    expect(snapshot, {'word_a'});
    expect(controller.savedIds, {'word_a', 'word_b'});
  });

  test('rapid repeated taps on the same word are ignored', () async {
    await controller.loadSavedWords();

    final first = controller.toggleSaved('word_a');

    expect(controller.isPending('word_a'), isTrue);

    final duplicates = List.generate(
      4,
      (_) => controller.toggleSaved('word_a'),
    );

    final results = await Future.wait([first, ...duplicates]);

    expect(results.first, SavedWordOperationResult.success);

    expect(
      results.skip(1),
      everyElement(SavedWordOperationResult.alreadyPending),
    );

    expect(controller.savedIds, {'word_a'});
    expect(controller.isPending('word_a'), isFalse);
    expect(await repository.loadSavedIds(), {'word_a'});
  });

  test('different words can be queued independently', () async {
    await controller.loadSavedWords();

    final first = controller.toggleSaved('word_a');
    final second = controller.toggleSaved('word_b');
    final third = controller.toggleSaved('word_c');

    expect(controller.isPending('word_a'), isTrue);
    expect(controller.isPending('word_b'), isTrue);
    expect(controller.isPending('word_c'), isTrue);
    expect(controller.isPending('word_d'), isFalse);

    final results = await Future.wait([first, second, third]);

    expect(results, everyElement(SavedWordOperationResult.success));

    expect(controller.savedIds, {'word_a', 'word_b', 'word_c'});

    expect(controller.isPending('word_a'), isFalse);
    expect(controller.isPending('word_b'), isFalse);
    expect(controller.isPending('word_c'), isFalse);

    expect(await repository.loadSavedIds(), controller.savedIds);
  });

  test('invalid IDs are rejected without changing state', () async {
    await controller.loadSavedWords();

    expect(await controller.toggleSaved(''), SavedWordOperationResult.failed);

    expect(
      await controller.toggleSaved('   '),
      SavedWordOperationResult.failed,
    );

    expect(controller.savedIds, isEmpty);
    expect(controller.isPending(''), isFalse);
    expect(await repository.loadSavedIds(), isEmpty);
  });

  test('failed save preserves state and allows retry', () async {
    await controller.toggleSaved('word_a');

    await db.execute("""
      CREATE TRIGGER reject_bookmark
      BEFORE INSERT ON saved_words
      BEGIN
        SELECT RAISE(ABORT, 'Simulated bookmark failure');
      END
    """);

    final failed = await controller.toggleSaved('word_b');

    expect(failed, SavedWordOperationResult.failed);
    expect(controller.savedIds, {'word_a'});
    expect(controller.isPending('word_b'), isFalse);
    expect(await repository.loadSavedIds(), {'word_a'});

    await db.execute('DROP TRIGGER reject_bookmark');

    final retried = await controller.toggleSaved('word_b');

    expect(retried, SavedWordOperationResult.success);
    expect(controller.savedIds, {'word_a', 'word_b'});
  });

  test('failed removal preserves the saved bookmark', () async {
    await controller.toggleSaved('word_a');

    await db.execute("""
      CREATE TRIGGER reject_removal
      BEFORE DELETE ON saved_words
      BEGIN
        SELECT RAISE(ABORT, 'Simulated removal failure');
      END
    """);

    final result = await controller.toggleSaved('word_a');

    expect(result, SavedWordOperationResult.failed);
    expect(controller.isSaved('word_a'), isTrue);
    expect(controller.isPending('word_a'), isFalse);
    expect(await repository.loadSavedIds(), {'word_a'});

    await db.execute('DROP TRIGGER reject_removal');

    expect(
      await controller.toggleSaved('word_a'),
      SavedWordOperationResult.success,
    );

    expect(controller.savedIds, isEmpty);
  });

  test('failed operation does not block other queued words', () async {
    await controller.loadSavedWords();

    await db.execute("""
      CREATE TRIGGER reject_specific_bookmark
      BEFORE INSERT ON saved_words
      WHEN NEW.word_id = 'word_a'
      BEGIN
        SELECT RAISE(ABORT, 'Simulated bookmark failure');
      END
    """);

    final first = controller.toggleSaved('word_a');
    final second = controller.toggleSaved('word_b');

    final results = await Future.wait([first, second]);

    expect(results, [
      SavedWordOperationResult.failed,
      SavedWordOperationResult.success,
    ]);

    expect(controller.savedIds, {'word_b'});
    expect(controller.isPending('word_a'), isFalse);
    expect(controller.isPending('word_b'), isFalse);
    expect(await repository.loadSavedIds(), {'word_b'});
  });
}
