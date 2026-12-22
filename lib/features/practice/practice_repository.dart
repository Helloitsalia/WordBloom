import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';
import '../garden/learning_progress_repository.dart';

class PracticeSnapshot {
  const PracticeSnapshot({
    required this.date,
    required this.usedQuestions,
    required this.bonusQuestions,
  });

  static const int freeDailyQuestions = 5;
  static const int questionsPerReward = 5;

  final String date;
  final int usedQuestions;
  final int bonusQuestions;

  int get totalAllowance => freeDailyQuestions + bonusQuestions;

  int get remainingQuestions =>
      (totalAllowance - usedQuestions).clamp(0, 1000000);

  bool get canPractice => remainingQuestions > 0;
}

class PracticeAnswerResult {
  const PracticeAnswerResult({
    required this.accepted,
    required this.isCorrect,
    required this.newlyScored,
    required this.leafDelta,
    required this.balance,
    required this.practice,
  });

  final bool accepted;
  final bool isCorrect;
  final bool newlyScored;
  final int leafDelta;
  final int balance;
  final PracticeSnapshot practice;
}

class PracticeRepository {
  PracticeRepository._();

  static final PracticeRepository instance = PracticeRepository._();

  final LearningProgressRepository _learning =
      LearningProgressRepository.instance;

  static String dateKey([DateTime? date]) {
    final day = date ?? DateTime.now();

    return '${day.year}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
  }

  Future<PracticeSnapshot> loadPractice() async {
    final date = dateKey();
    final db = await UserDatabaseService.instance.database;

    return _readPractice(db, date);
  }

  Future<PracticeSnapshot> _readPractice(
    DatabaseExecutor executor,
    String date,
  ) async {
    final rows = await executor.query(
      'daily_practice',
      where: 'activity_date = ?',
      whereArgs: [date],
      limit: 1,
    );

    if (rows.isEmpty) {
      return PracticeSnapshot(date: date, usedQuestions: 0, bonusQuestions: 0);
    }

    return PracticeSnapshot(
      date: date,
      usedQuestions: rows.first['used_questions'] as int,
      bonusQuestions: rows.first['bonus_questions'] as int,
    );
  }

  Future<int> _readBalance(DatabaseExecutor executor) async {
    final rows = await executor.query(
      'leaf_balance',
      columns: ['balance'],
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (rows.length != 1) {
      throw StateError('Leaf balance record is missing.');
    }

    return rows.first['balance'] as int;
  }

  Future<void> _ensurePracticeDay(
    DatabaseExecutor executor,
    String date,
  ) async {
    await executor.insert('daily_practice', {
      'activity_date': date,
      'used_questions': 0,
      'bonus_questions': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<PracticeAnswerResult> submitAnswer({
    required String wordId,
    required bool isCorrect,
  }) async {
    if (wordId.trim().isEmpty) {
      throw ArgumentError('Word ID cannot be empty.');
    }

    final date = dateKey();
    final db = await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      final practice = await _readPractice(txn, date);
      final balanceBefore = await _readBalance(txn);

      // Never consume a question beyond the daily allowance.
      if (!practice.canPractice) {
        return PracticeAnswerResult(
          accepted: false,
          isCorrect: isCorrect,
          newlyScored: false,
          leafDelta: 0,
          balance: balanceBefore,
          practice: practice,
        );
      }

      await _ensurePracticeDay(txn, date);

      // A word can affect the leaf balance only once per day.
      final scored = await txn.query(
        'scored_words',
        where: 'activity_date = ? AND word_id = ?',
        whereArgs: [date, wordId],
        limit: 1,
      );

      final newlyScored = scored.isEmpty;
      var balanceAfter = balanceBefore;

      if (newlyScored) {
        balanceAfter = isCorrect
            ? balanceBefore + 1
            : balanceBefore > 0
            ? balanceBefore - 1
            : 0;

        await txn.insert('scored_words', {
          'activity_date': date,
          'word_id': wordId,
        });

        final updated = await txn.update(
          'leaf_balance',
          {'balance': balanceAfter},
          where: 'id = ?',
          whereArgs: [1],
        );

        if (updated != 1) {
          throw StateError('Could not update leaf balance.');
        }
      }

      // Preserve existing learning rules.
      if (isCorrect) {
        await _learning.recordCorrectWord(txn, wordId);

        // Already planted words remain planted.
        await _learning.addToRepeat(txn, wordId);
      } else {
        // Incorrect words always move to Repeat.
        await _learning.movePlantedWordToRepeat(txn, wordId);
      }

      // Record completed question usage.
      final updatedPractice = await txn.update(
        'daily_practice',
        {'used_questions': practice.usedQuestions + 1},
        where: 'activity_date = ?',
        whereArgs: [date],
      );

      if (updatedPractice != 1) {
        throw StateError('Could not update daily practice.');
      }

      // Streak activity belongs to the same transaction.
      await txn.insert('activity_days', {
        'activity_date': date,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      return PracticeAnswerResult(
        accepted: true,
        isCorrect: isCorrect,
        newlyScored: newlyScored,
        leafDelta: balanceAfter - balanceBefore,
        balance: balanceAfter,
        practice: PracticeSnapshot(
          date: date,
          usedQuestions: practice.usedQuestions + 1,
          bonusQuestions: practice.bonusQuestions,
        ),
      );
    });
  }
}
