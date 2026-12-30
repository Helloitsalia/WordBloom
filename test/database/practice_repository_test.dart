import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:wordbloom/data/services/user_database_service.dart';
import 'package:wordbloom/features/practice/practice_repository.dart';
import 'package:wordbloom/features/premium/entitlement_service.dart';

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
    for (var i = 0; i < 10; i++) {
      final result = await answer('word_$i');
      expect(result.accepted, isTrue);
    }
  }

  test('new user starts with ten free questions', () async {
    final result = await repository.loadPractice();

    expect(result.usedQuestions, 0);
    expect(result.bonusQuestions, 0);
    expect(result.remainingQuestions, 10);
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

  test('eleventh question is rejected without bonus allowance', () async {
    await exhaustAllowance();

    final result = await answer('word_extra');

    expect(result.accepted, isFalse);
    expect(result.leafDelta, 0);
    expect(result.practice.remainingQuestions, 0);
    expect(await balance(), 10);
    expect(await count('practice_submissions'), 10);
    expect(await count('scored_words'), 10);
  });

  test('reward grants ten additional questions', () async {
    await exhaustAllowance();

    final reward = await repository.grantRewardedQuestions();

    expect(reward.bonusQuestions, 10);
    expect(reward.remainingQuestions, 10);
    expect(reward.usedQuestions, 10);

    for (var i = 0; i < 10; i++) {
      expect((await answer('bonus_$i')).accepted, isTrue);
    }

    expect((await answer('extra')).accepted, isFalse);
    expect(await count('practice_submissions'), 20);
  });

  test('daily allowance resets on the next calendar day', () async {
    await exhaustAllowance();
    await repository.grantRewardedQuestions();

    now = DateTime(2026, 12, 23);

    final result = await repository.loadPractice();

    expect(result.date, '2026-12-23');
    expect(result.usedQuestions, 0);
    expect(result.bonusQuestions, 0);
    expect(result.remainingQuestions, 10);
    expect(await balance(), 10);
  });

  test('correct answer updates learning progress', () async {
    await answer('word_a');

    final row = (await db.query('learning_progress')).single;

    expect(row['word_id'], 'word_a');
    expect(row['practiced_correctly'], 1);
    expect(row['status'], 'planted');
    expect(await count('activity_days'), 1);
  });

  test('first incorrect answer automatically enters Repeat', () async {
    await answer('word_a', correct: false);

    final row = (await db.query('learning_progress')).single;

    expect(row['status'], 'repeat');
    expect(row['practiced_correctly'], 0);
  });

  test('correct answer moves a Repeat word to Planted', () async {
    await answer('word_a', correct: false);
    await answer('word_a');

    final row = (await db.query('learning_progress')).single;

    expect(row['status'], 'planted');
    expect(row['practiced_correctly'], 1);
    expect(await count('learning_progress'), 1);
  });

  test('repeated correct answers do not create duplicate words', () async {
    await answer('word_a');
    await answer('word_a');

    final row = (await db.query('learning_progress')).single;

    expect(row['status'], 'planted');
    expect(row['practiced_correctly'], 1);
    expect(await count('learning_progress'), 1);
    expect(await balance(), 1);
  });

  test(
    'replayed submission does not overwrite newer learning status',
    () async {
      final originalId = PracticeRepository.createSubmissionId();

      await answer('word_a', id: originalId);
      await answer('word_a', correct: false);

      final replay = await answer('word_a', id: originalId);

      expect(replay.replayed, isTrue);

      final row = (await db.query('learning_progress')).single;

      expect(row['status'], 'repeat');
      expect(row['practiced_correctly'], 1);
      expect(await count('practice_submissions'), 2);
    },
  );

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

  test('redeems five leaves for ten questions', () async {
    await exhaustAllowance();

    final result = await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    expect(result.accepted, isTrue);
    expect(result.replayed, isFalse);
    expect(result.balance, 5);
    expect(await balance(), 5);
    expect(result.practice.usedQuestions, 10);
    expect(result.practice.bonusQuestions, 10);
    expect(result.practice.remainingQuestions, 10);
    expect(await count('practice_redemptions'), 1);
    expect(await count('practice_submissions'), 10);
    expect(await count('scored_words'), 10);
  });

  test('rejects redemption with insufficient leaves', () async {
    await exhaustAllowance();
    await db.update('leaf_balance', {'balance': 4}, where: 'id = 1');

    final result = await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    expect(result.accepted, isFalse);
    expect(result.status, PracticeRedemptionStatus.insufficientLeaves);
    expect(await balance(), 4);
    expect(result.practice.remainingQuestions, 0);
    expect(await count('practice_redemptions'), 0);
  });

  test('rejects redemption while questions remain', () async {
    await db.update('leaf_balance', {'balance': 20}, where: 'id = 1');

    final result = await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    expect(result.accepted, isFalse);
    expect(result.status, PracticeRedemptionStatus.allowanceRemaining);
    expect(await balance(), 20);
    expect(await count('practice_redemptions'), 0);
  });

  test('duplicate redemption does not charge twice', () async {
    await exhaustAllowance();

    final id = PracticeRepository.createRedemptionId();

    final results = await Future.wait(
      List.generate(5, (_) => repository.redeemQuestions(redemptionId: id)),
    );

    expect(results.every((result) => result.accepted), isTrue);
    expect(results.where((result) => !result.replayed).length, 1);
    expect(await balance(), 5);
    expect(await count('practice_redemptions'), 1);
    expect((await repository.loadPractice()).bonusQuestions, 10);
  });

  test('different concurrent redemption IDs charge only once', () async {
    await exhaustAllowance();

    final results = await Future.wait(
      List.generate(
        5,
        (_) => repository.redeemQuestions(
          redemptionId: PracticeRepository.createRedemptionId(),
        ),
      ),
    );

    expect(results.where((result) => result.accepted).length, 1);
    expect(await balance(), 5);
    expect(await count('practice_redemptions'), 1);
  });

  test('can redeem again after using purchased questions', () async {
    await exhaustAllowance();

    await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    for (var i = 0; i < 10; i++) {
      expect((await answer('word_$i')).accepted, isTrue);
    }

    final second = await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    expect(second.accepted, isTrue);
    expect(await balance(), 0);
    expect(second.practice.remainingQuestions, 10);
    expect(second.practice.bonusQuestions, 20);
    expect(await count('practice_redemptions'), 2);
  });

  test('purchased questions expire on the next day', () async {
    await exhaustAllowance();

    await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    now = DateTime(2026, 12, 23);

    final practice = await repository.loadPractice();

    expect(practice.remainingQuestions, 10);
    expect(practice.bonusQuestions, 0);
    expect(await balance(), 5);
    expect(await count('practice_redemptions'), 1);
  });

  test('failed redemption rolls back balance and allowance', () async {
    await exhaustAllowance();

    await db.execute('''
      CREATE TRIGGER force_redemption_failure
      BEFORE INSERT ON practice_redemptions
      BEGIN
        SELECT RAISE(ABORT, 'Simulated redemption failure');
      END
    ''');

    final id = PracticeRepository.createRedemptionId();

    await expectLater(
      repository.redeemQuestions(redemptionId: id),
      throwsA(isA<DatabaseException>()),
    );

    expect(await balance(), 10);
    expect((await repository.loadPractice()).bonusQuestions, 0);
    expect(await count('practice_redemptions'), 0);

    await db.execute('DROP TRIGGER force_redemption_failure');

    final retry = await repository.redeemQuestions(redemptionId: id);

    expect(retry.accepted, isTrue);
    expect(await balance(), 5);
    expect(retry.practice.remainingQuestions, 10);
  });

  test('DEV reset clears allowance without deleting user progress', () async {
    await exhaustAllowance();

    await repository.redeemQuestions(
      redemptionId: PracticeRepository.createRedemptionId(),
    );

    final tables = [
      'leaf_balance',
      'scored_words',
      'practice_submissions',
      'practice_redemptions',
      'learning_progress',
      'activity_days',
      'saved_words',
    ];

    final snapshots = <String, List<Map<String, Object?>>>{};

    for (final table in tables) {
      snapshots[table] = await db.query(table);
    }

    final before = await repository.loadPractice();

    expect(before.usedQuestions, 10);
    expect(before.bonusQuestions, 10);

    final reset = await repository.debugResetDailyQuestions();

    expect(reset.usedQuestions, 0);
    expect(reset.bonusQuestions, 0);
    expect(reset.remainingQuestions, 10);
    expect(reset.canPractice, isTrue);

    for (final table in tables) {
      expect(
        await db.query(table),
        snapshots[table],
        reason: 'DEV reset unexpectedly modified $table',
      );
    }
  });

  group('Pro membership', () {
    final entitlement = EntitlementService.instance;

    setUp(() {
      entitlement.debugSetPro(false);
    });

    tearDown(() {
      entitlement.debugSetPro(false);
    });

    test('Pro can continue after exhausting free allowance', () async {
      await exhaustAllowance();

      entitlement.debugSetPro(true);

      final result = await answer('word_extra');

      expect(result.accepted, isTrue);
      expect(result.practice.usedQuestions, 11);
      expect(result.practice.bonusQuestions, 0);
      expect(await balance(), 11);
    });

    test('Pro can complete multiple sessions', () async {
      entitlement.debugSetPro(true);

      for (var i = 0; i < 35; i++) {
        final result = await answer('pro_word_$i');
        expect(result.accepted, isTrue);
      }

      final practice = await repository.loadPractice();

      expect(practice.usedQuestions, 35);
      expect(practice.bonusQuestions, 0);
      expect(await balance(), 35);
      expect(await count('practice_submissions'), 35);
    });

    test('Pro repeated words do not earn duplicate leaves', () async {
      entitlement.debugSetPro(true);

      await exhaustAllowance();

      final result = await answer('word_0');

      expect(result.accepted, isTrue);
      expect(result.newlyScored, isFalse);
      expect(result.leafDelta, 0);
      expect(await balance(), 10);
      expect(result.practice.usedQuestions, 11);
    });

    test('Pro duplicate submissions remain idempotent', () async {
      entitlement.debugSetPro(true);

      await exhaustAllowance();

      final id = PracticeRepository.createSubmissionId();

      final first = await answer('pro_extra', id: id);
      final second = await answer('pro_extra', id: id);

      expect(first.accepted, isTrue);
      expect(second.replayed, isTrue);
      expect(await balance(), 11);
      expect(await count('practice_submissions'), 11);
      expect((await repository.loadPractice()).usedQuestions, 11);
    });

    test('Pro cannot spend leaves on extra questions', () async {
      await exhaustAllowance();

      entitlement.debugSetPro(true);

      final result = await repository.redeemQuestions(
        redemptionId: PracticeRepository.createRedemptionId(),
      );

      expect(result.accepted, isFalse);
      expect(result.status, PracticeRedemptionStatus.allowanceRemaining);
      expect(await balance(), 10);
      expect(await count('practice_redemptions'), 0);
      expect((await repository.loadPractice()).bonusQuestions, 0);
    });

    test('Pro cannot receive rewarded questions', () async {
      await exhaustAllowance();

      entitlement.debugSetPro(true);

      await expectLater(
        repository.grantRewardedQuestions(),
        throwsA(isA<StateError>()),
      );

      expect((await repository.loadPractice()).bonusQuestions, 0);
      expect(await balance(), 10);
    });

    test('downgrade enforces daily allowance without data loss', () async {
      entitlement.debugSetPro(true);

      for (var i = 0; i < 20; i++) {
        expect((await answer('pro_word_$i')).accepted, isTrue);
      }

      final progressBefore = await db.query('learning_progress');

      entitlement.debugSetPro(false);

      final result = await answer('blocked_word');

      expect(result.accepted, isFalse);
      expect(result.practice.usedQuestions, 20);
      expect(await balance(), 20);
      expect(await count('practice_submissions'), 20);
      expect(await db.query('learning_progress'), progressBefore);
    });

    test('downgraded member receives normal allowance next day', () async {
      entitlement.debugSetPro(true);

      await exhaustAllowance();
      await answer('pro_extra');

      entitlement.debugSetPro(false);

      now = DateTime(2026, 12, 23);

      final practice = await repository.loadPractice();

      expect(practice.usedQuestions, 0);
      expect(practice.remainingQuestions, 10);
      expect((await answer('next_day_word')).accepted, isTrue);
      expect(await balance(), 12);
    });
  });
}
