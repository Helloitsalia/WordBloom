import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';
import '../garden/learning_progress_repository.dart';
import '../premium/entitlement_service.dart';

class PracticeSnapshot {
  const PracticeSnapshot({
    required this.date,
    required this.usedQuestions,
    required this.bonusQuestions,
  });

  static const int freeDailyQuestions = 10;
  static const int questionsPerReward = 10;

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
    this.replayed = false,
  });

  final bool accepted;
  final bool isCorrect;
  final bool newlyScored;
  final int leafDelta;
  final int balance;
  final PracticeSnapshot practice;
  final bool replayed;
}

enum PracticeRedemptionStatus {
  purchased,
  insufficientLeaves,
  allowanceRemaining,
}

class PracticeRedemptionResult {
  const PracticeRedemptionResult({
    required this.status,
    required this.balance,
    required this.practice,
    this.replayed = false,
  });

  final PracticeRedemptionStatus status;
  final int balance;
  final PracticeSnapshot practice;
  final bool replayed;

  bool get accepted => status == PracticeRedemptionStatus.purchased;
}

class PracticeRepository {
  PracticeRepository._([this._database, this._clock]);

  factory PracticeRepository.forTesting({
    required Database database,
    required DateTime Function() clock,
  }) {
    return PracticeRepository._(database, clock);
  }

  final Database? _database;
  final DateTime Function()? _clock;

  DateTime _now() => _clock?.call() ?? DateTime.now();

  static final PracticeRepository instance = PracticeRepository._();

  static final Random _random = Random.secure();

  final LearningProgressRepository _learning =
      LearningProgressRepository.instance;

  static String createSubmissionId() {
    return List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String dateKey([DateTime? date]) {
    final day = date ?? DateTime.now();

    return '${day.year}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
  }

  Future<PracticeSnapshot> loadPractice() async {
    final date = dateKey(_now());
    final db = _database ?? await UserDatabaseService.instance.database;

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

  Future<PracticeAnswerResult?> _readSubmission(
    DatabaseExecutor executor, {
    required String submissionId,
    required String wordId,
    required bool isCorrect,
  }) async {
    final rows = await executor.query(
      'practice_submissions',
      where: 'submission_id = ?',
      whereArgs: [submissionId],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final row = rows.first;

    if (row['word_id'] != wordId || row['is_correct'] != (isCorrect ? 1 : 0)) {
      throw StateError('Submission ID was reused for a different answer.');
    }

    return PracticeAnswerResult(
      accepted: true,
      isCorrect: row['is_correct'] == 1,
      newlyScored: row['newly_scored'] == 1,
      leafDelta: row['leaf_delta'] as int,
      balance: row['balance_after'] as int,
      practice: PracticeSnapshot(
        date: row['activity_date'] as String,
        usedQuestions: row['used_questions_after'] as int,
        bonusQuestions: row['bonus_questions'] as int,
      ),
      replayed: true,
    );
  }

  Future<PracticeAnswerResult> submitAnswer({
    required String submissionId,
    required String wordId,
    required bool isCorrect,
  }) async {
    if (wordId.trim().isEmpty) {
      throw ArgumentError('Word ID cannot be empty.');
    }

    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(submissionId)) {
      throw ArgumentError('Invalid submission ID.');
    }

    final date = dateKey(_now());
    final db = _database ?? await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      // Recover a committed submission before checking
      // today's allowance or changing any records.
      final previous = await _readSubmission(
        txn,
        submissionId: submissionId,
        wordId: wordId,
        isCorrect: isCorrect,
      );

      if (previous != null) {
        return previous;
      }

      final practice = await _readPractice(txn, date);
      final balanceBefore = await _readBalance(txn);

      if (!practice.canPractice &&
          !EntitlementService.instance.hasUnlimitedPractice) {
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

      if (isCorrect) {
        await _learning.recordCorrectWord(txn, wordId);
        await _learning.addToRepeat(txn, wordId);
      } else {
        await _learning.movePlantedWordToRepeat(txn, wordId);
      }

      final usedAfter = practice.usedQuestions + 1;
      final leafDelta = balanceAfter - balanceBefore;

      final updatedPractice = await txn.update(
        'daily_practice',
        {'used_questions': usedAfter},
        where: 'activity_date = ?',
        whereArgs: [date],
      );

      if (updatedPractice != 1) {
        throw StateError('Could not update daily practice.');
      }

      await txn.insert('activity_days', {
        'activity_date': date,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      // Save the result inside the same transaction.
      await txn.insert('practice_submissions', {
        'submission_id': submissionId,
        'activity_date': date,
        'word_id': wordId,
        'is_correct': isCorrect ? 1 : 0,
        'newly_scored': newlyScored ? 1 : 0,
        'leaf_delta': leafDelta,
        'balance_after': balanceAfter,
        'used_questions_after': usedAfter,
        'bonus_questions': practice.bonusQuestions,
      });

      return PracticeAnswerResult(
        accepted: true,
        isCorrect: isCorrect,
        newlyScored: newlyScored,
        leafDelta: leafDelta,
        balance: balanceAfter,
        practice: PracticeSnapshot(
          date: date,
          usedQuestions: usedAfter,
          bonusQuestions: practice.bonusQuestions,
        ),
      );
    });
  }

  static const int redemptionCost = 5;
  static const int questionsPerRedemption = 10;

  static String createRedemptionId() => createSubmissionId();

  Future<PracticeRedemptionResult> redeemQuestions({
    required String redemptionId,
  }) async {
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(redemptionId)) {
      throw ArgumentError('Invalid redemption ID.');
    }

    final date = dateKey(_now());
    final db = _database ?? await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      final receipts = await txn.query(
        'practice_redemptions',
        where: 'redemption_id = ?',
        whereArgs: [redemptionId],
        limit: 1,
      );

      if (receipts.isNotEmpty) {
        final receipt = receipts.single;

        return PracticeRedemptionResult(
          status: PracticeRedemptionStatus.purchased,
          balance: receipt['balance_after'] as int,
          practice: PracticeSnapshot(
            date: receipt['activity_date'] as String,
            usedQuestions: receipt['used_questions_after'] as int,
            bonusQuestions: receipt['bonus_questions_after'] as int,
          ),
          replayed: true,
        );
      }

      final practice = await _readPractice(txn, date);
      final balanceBefore = await _readBalance(txn);

      if (practice.canPractice ||
          EntitlementService.instance.hasUnlimitedPractice) {
        return PracticeRedemptionResult(
          status: PracticeRedemptionStatus.allowanceRemaining,
          balance: balanceBefore,
          practice: practice,
        );
      }

      if (balanceBefore < redemptionCost) {
        return PracticeRedemptionResult(
          status: PracticeRedemptionStatus.insufficientLeaves,
          balance: balanceBefore,
          practice: practice,
        );
      }

      final balanceAfter = balanceBefore - redemptionCost;
      final bonusAfter = practice.bonusQuestions + questionsPerRedemption;

      await _ensurePracticeDay(txn, date);

      final updatedBalance = await txn.update(
        'leaf_balance',
        {'balance': balanceAfter},
        where: 'id = ?',
        whereArgs: [1],
      );

      if (updatedBalance != 1) {
        throw StateError('Could not deduct LeafPoints.');
      }

      final updatedPractice = await txn.update(
        'daily_practice',
        {'bonus_questions': bonusAfter},
        where: 'activity_date = ?',
        whereArgs: [date],
      );

      if (updatedPractice != 1) {
        throw StateError('Could not grant purchased questions.');
      }

      await txn.insert('practice_redemptions', {
        'redemption_id': redemptionId,
        'activity_date': date,
        'leaves_spent': redemptionCost,
        'questions_granted': questionsPerRedemption,
        'balance_after': balanceAfter,
        'used_questions_after': practice.usedQuestions,
        'bonus_questions_after': bonusAfter,
      });

      return PracticeRedemptionResult(
        status: PracticeRedemptionStatus.purchased,
        balance: balanceAfter,
        practice: PracticeSnapshot(
          date: date,
          usedQuestions: practice.usedQuestions,
          bonusQuestions: bonusAfter,
        ),
      );
    });
  }

  Future<PracticeSnapshot> grantRewardedQuestions() async {
    final date = dateKey(_now());
    final db = _database ?? await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      if (!EntitlementService.instance.canUseRewardedAds) {
        throw StateError('Rewarded questions are unavailable for Pro members.');
      }

      await _ensurePracticeDay(txn, date);

      final practice = await _readPractice(txn, date);

      final bonusAfter =
          practice.bonusQuestions + PracticeSnapshot.questionsPerReward;

      final updated = await txn.update(
        'daily_practice',
        {'bonus_questions': bonusAfter},
        where: 'activity_date = ?',
        whereArgs: [date],
      );

      if (updated != 1) {
        throw StateError('Could not grant bonus questions.');
      }

      return PracticeSnapshot(
        date: date,
        usedQuestions: practice.usedQuestions,
        bonusQuestions: bonusAfter,
      );
    });
  }

  Future<PracticeSnapshot> debugResetDailyQuestions() async {
    if (!kDebugMode) {
      throw StateError('Daily question reset is available only in debug mode.');
    }

    final date = dateKey(_now());
    final db = _database ?? await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      await _ensurePracticeDay(txn, date);

      final updated = await txn.update(
        'daily_practice',
        {'used_questions': 0, 'bonus_questions': 0},
        where: 'activity_date = ?',
        whereArgs: [date],
      );

      if (updated != 1) {
        throw StateError('Could not reset daily questions.');
      }

      return _readPractice(txn, date);
    });
  }
}
