import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/features/practice/practice_repository.dart';

void main() {
  late Database db;
  late PracticeRepository repository;
  late DateTime now;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    now = DateTime(2026, 12, 22, 10);

    final service = UserDatabaseService.forTesting(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );

    db = await service.database;

    repository = PracticeRepository.forTesting(database: db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  Future<PracticeAnswerResult> answer(
    String word, {
    bool correct = true,
    String? id,
  }) {
    return repository.submitAnswer(
      submissionId: id ?? PracticeRepository.createSubmissionId(),
      wordId: word,
      isCorrect: correct,
    );
  }

  Future<int> balance() async {
    final rows = await db.query('leaf_balance');
    return rows.single['balance'] as int;
  }

  Future<int> count(String table) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM $table');

    return rows.single['total'] as int;
  }

  Future<void> exhaustAllowance() async {
    for (var i = 0; i < 5; i++) {
      final result = await answer('word_$i');
      expect(result.accepted, isTrue);
    }
  }

  test('new user starts with five free questions', () async {
    final result = await repository.loadPractice();

    expect(result.usedQuestions, 0);
    expect(result.bonusQuestions, 0);
    expect(result.remainingQuestions, 5);
    expect(result.canPractice, isTrue);
  });

  test('correct answer earns one LeafPoint', () async {
    final result = await answer('word_a');

    expect(result.accepted, isTrue);
    expect(result.newlyScored, isTrue);
    expect(result.leafDelta, 1);
    expect(result.balance, 1);
    expect(await balance(), 1);
    expect(result.practice.usedQuestions, 1);
  });

  test('incorrect answer deducts one LeafPoint', () async {
    await answer('word_a');

    final result = await answer('word_b', correct: false);

    expect(result.leafDelta, -1);
    expect(await balance(), 0);
  });

  test('LeafPoints cannot become negative', () async {
    final result = await answer('word_a', correct: false);

    expect(result.accepted, isTrue);
    expect(result.leafDelta, 0);
    expect(result.balance, 0);
    expect(await balance(), 0);
    expect(result.practice.usedQuestions, 1);
  });

  test('same word is scored only once per day', () async {
    await answer('word_a');

    final second = await answer('word_a');
    final third = await answer('word_a', correct: false);

    expect(second.newlyScored, isFalse);
    expect(third.newlyScored, isFalse);
    expect(second.leafDelta, 0);
    expect(third.leafDelta, 0);
    expect(await balance(), 1);
    expect(await count('scored_words'), 1);
    expect(await count('practice_submissions'), 3);
    expect(third.practice.usedQuestions, 3);
  });

  test('same word can earn points on a new day', () async {
    await answer('word_a');

    now = DateTime(2026, 12, 23, 0, 1);

    final result = await answer('word_a');

    expect(result.newlyScored, isTrue);
    expect(result.leafDelta, 1);
    expect(await balance(), 2);
    expect(await count('scored_words'), 2);
    expect(result.practice.usedQuestions, 1);
  });

  test('duplicate submission does not charge twice', () async {
    final id = PracticeRepository.createSubmissionId();

    final first = await answer('word_a', id: id);
    final second = await answer('word_a', id: id);

    expect(first.replayed, isFalse);
    expect(second.replayed, isTrue);
    expect(second.accepted, isTrue);
    expect(second.leafDelta, first.leafDelta);
    expect(await balance(), 1);
    expect(await count('practice_submissions'), 1);

    final practice = await repository.loadPractice();
    expect(practice.usedQuestions, 1);
  });

  test('conflicting duplicate submission is rejected', () async {
    final id = PracticeRepository.createSubmissionId();

    await answer('word_a', id: id);

    await expectLater(answer('word_b', id: id), throwsA(isA<StateError>()));

    await expectLater(
      answer('word_a', id: id, correct: false),
      throwsA(isA<StateError>()),
    );

    expect(await balance(), 1);
    expect(await count('practice_submissions'), 1);
    expect((await repository.loadPractice()).usedQuestions, 1);
  });

  test('sixth question is rejected without bonus allowance', () async {
    await exhaustAllowance();

    final result = await answer('word_extra');

    expect(result.accepted, isFalse);
    expect(result.leafDelta, 0);
    expect(result.practice.remainingQuestions, 0);
    expect(await balance(), 5);
    expect(await count('practice_submissions'), 5);
    expect(await count('scored_words'), 5);
  });

  test('reward grants five additional questions', () async {
    await exhaustAllowance();

    final reward = await repository.grantRewardedQuestions();

    expect(reward.bonusQuestions, 5);
    expect(reward.remainingQuestions, 5);
    expect(reward.usedQuestions, 5);

    for (var i = 0; i < 5; i++) {
      expect((await answer('bonus_$i')).accepted, isTrue);
    }

    expect((await answer('extra')).accepted, isFalse);
    expect(await count('practice_submissions'), 10);
  });

  test('daily allowance resets on the next calendar day', () async {
    await exhaustAllowance();
    await repository.grantRewardedQuestions();

    now = DateTime(2026, 12, 23);

    final result = await repository.loadPractice();

    expect(result.date, '2026-12-23');
    expect(result.usedQuestions, 0);
    expect(result.bonusQuestions, 0);
    expect(result.remainingQuestions, 5);
    expect(await balance(), 5);
  });

  test('correct answer updates learning progress', () async {
    await answer('word_a');

    final row = (await db.query('learning_progress')).single;

    expect(row['word_id'], 'word_a');
    expect(row['practiced_correctly'], 1);
    expect(row['status'], 'repeat');
    expect(await count('activity_days'), 1);
  });

  test('incorrect answer moves planted word to Repeat', () async {
    await db.insert('learning_progress', {
      'word_id': 'word_a',
      'status': 'planted',
      'practiced_correctly': 1,
    });

    await answer('word_a', correct: false);

    final row = (await db.query('learning_progress')).single;

    expect(row['status'], 'repeat');
    expect(row['practiced_correctly'], 1);
  });

  test('concurrent duplicate submissions are processed once', () async {
    final id = PracticeRepository.createSubmissionId();

    final results = await Future.wait(
      List.generate(5, (_) => answer('word_a', id: id)),
    );

    expect(results.every((result) => result.accepted), isTrue);
    expect(results.where((result) => !result.replayed).length, 1);
    expect(results.where((result) => result.replayed).length, 4);

    expect(await balance(), 1);
    expect(await count('practice_submissions'), 1);
    expect(await count('scored_words'), 1);
    expect((await repository.loadPractice()).usedQuestions, 1);
  });

  test('failed transaction restores all affected records', () async {
    await answer('existing_word');

    final tables = [
      'learning_progress',
      'leaf_balance',
      'scored_words',
      'daily_practice',
      'activity_days',
      'practice_submissions',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    now = DateTime(2026, 12, 23);

    await db.execute('''
      CREATE TRIGGER force_submission_failure
      BEFORE INSERT ON practice_submissions
      BEGIN
        SELECT RAISE(ABORT, 'Simulated submission failure');
      END
    ''');

    final id = PracticeRepository.createSubmissionId();

    await expectLater(
      answer('new_word', id: id),
      throwsA(isA<DatabaseException>()),
    );

    for (final table in tables) {
      expect(
        await db.query(table),
        snapshots[table],
        reason: 'Rollback failed for $table',
      );
    }

    await db.execute('DROP TRIGGER force_submission_failure');

    final retry = await answer('new_word', id: id);

    expect(retry.accepted, isTrue);
    expect(retry.replayed, isFalse);
    expect(retry.leafDelta, 1);
    expect(await balance(), 2);
    expect(retry.practice.usedQuestions, 1);
  });
}
