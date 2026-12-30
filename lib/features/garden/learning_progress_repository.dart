import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';

class LearningProgressSnapshot {
  LearningProgressSnapshot({
    required Set<String> correctWordIds,
    required Set<String> plantedWordIds,
    required Set<String> repeatWordIds,
  }) : correctWordIds = Set<String>.unmodifiable(correctWordIds),
       plantedWordIds = Set<String>.unmodifiable(plantedWordIds),
       repeatWordIds = Set<String>.unmodifiable(repeatWordIds);

  final Set<String> correctWordIds;
  final Set<String> plantedWordIds;
  final Set<String> repeatWordIds;
}

class LearningProgressRepository {
  LearningProgressRepository._();

  static final LearningProgressRepository instance =
      LearningProgressRepository._();

  static const String _table = 'learning_progress';

  void _validateWordId(String wordId) {
    if (wordId.trim().isEmpty) {
      throw ArgumentError('Word ID cannot be empty.');
    }
  }

  Future<LearningProgressSnapshot> loadProgress() async {
    final db = await UserDatabaseService.instance.database;

    return readProgress(db);
  }

  Future<LearningProgressSnapshot> readProgress(
    DatabaseExecutor executor,
  ) async {
    final rows = await executor.query(_table);

    final correct = <String>{};
    final planted = <String>{};
    final repeat = <String>{};

    for (final row in rows) {
      final wordId = row['word_id'] as String;
      final status = row['status'] as String;

      if (row['practiced_correctly'] == 1) {
        correct.add(wordId);
      }

      if (status == 'planted') {
        planted.add(wordId);
      } else if (status == 'repeat') {
        repeat.add(wordId);
      }
    }

    return LearningProgressSnapshot(
      correctWordIds: correct,
      plantedWordIds: planted,
      repeatWordIds: repeat,
    );
  }

  Future<void> _ensureWord(DatabaseExecutor executor, String wordId) async {
    _validateWordId(wordId);

    await executor.insert(_table, {
      'word_id': wordId,
      'status': 'unlearned',
      'practiced_correctly': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> recordPracticeAnswer(
    DatabaseExecutor executor,
    String wordId, {
    required bool isCorrect,
  }) async {
    await _ensureWord(executor, wordId);

    final updated = await executor.update(
      _table,
      {
        'status': isCorrect ? 'planted' : 'repeat',
        if (isCorrect) 'practiced_correctly': 1,
      },
      where: 'word_id = ?',
      whereArgs: [wordId],
    );

    if (updated != 1) {
      throw StateError('Could not update learning progress.');
    }
  }

  Future<void> recordCorrectWord(
    DatabaseExecutor executor,
    String wordId,
  ) async {
    await _ensureWord(executor, wordId);

    await executor.update(
      _table,
      {'practiced_correctly': 1},
      where: 'word_id = ?',
      whereArgs: [wordId],
    );
  }

  Future<void> plantWord(DatabaseExecutor executor, String wordId) async {
    await _ensureWord(executor, wordId);

    await executor.update(
      _table,
      {'status': 'planted'},
      where: 'word_id = ?',
      whereArgs: [wordId],
    );
  }

  Future<bool> addToRepeat(DatabaseExecutor executor, String wordId) async {
    await _ensureWord(executor, wordId);

    final updated = await executor.update(
      _table,
      {'status': 'repeat'},
      where: 'word_id = ? AND status != ?',
      whereArgs: [wordId, 'planted'],
    );

    return updated > 0;
  }

  Future<void> removeFromRepeat(
    DatabaseExecutor executor,
    String wordId,
  ) async {
    _validateWordId(wordId);

    await executor.update(
      _table,
      {'status': 'unlearned'},
      where: 'word_id = ? AND status = ?',
      whereArgs: [wordId, 'repeat'],
    );
  }

  Future<void> movePlantedWordToRepeat(
    DatabaseExecutor executor,
    String wordId,
  ) async {
    await _ensureWord(executor, wordId);

    await executor.update(
      _table,
      {'status': 'repeat'},
      where: 'word_id = ?',
      whereArgs: [wordId],
    );
  }
}
