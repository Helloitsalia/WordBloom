import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';
import '../../data/services/widget_service.dart';
import 'learning_progress_repository.dart';

class LearningProgressController extends ChangeNotifier {
  LearningProgressController._();

  static final LearningProgressController instance =
      LearningProgressController._();

  final LearningProgressRepository _repository =
      LearningProgressRepository.instance;

  final Set<String> _correctWords = {};
  final Set<String> _plantedWords = {};
  final Set<String> _repeatWords = {};

  bool _isLoaded = false;

  Future<void> _pendingOperation = Future<void>.value();

  bool get isLoaded => _isLoaded;

  int get correctlyPracticedCount => _correctWords.length;

  bool hasPracticedCorrectly(String wordId) => _correctWords.contains(wordId);

  int get learnedWordsCount => _plantedWords.length;

  bool isPlanted(String wordId) => _plantedWords.contains(wordId);

  int get repeatWordsCount => _repeatWords.length;

  bool isInRepeat(String wordId) => _repeatWords.contains(wordId);

  Set<String> get repeatWordIds => Set.unmodifiable(_repeatWords);

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingOperation.then<T>((_) => operation());

    _pendingOperation = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  Future<void> load() {
    return _serialize(() async {
      if (_isLoaded) return;

      final snapshot = await _repository.loadProgress();

      _applySnapshot(snapshot);
    });
  }

  Future<void> refresh() {
    return _serialize(() async {
      final snapshot = await _repository.loadProgress();

      _applySnapshot(snapshot);
    });
  }

  void _applySnapshot(LearningProgressSnapshot snapshot) {
    final changed =
        !_isLoaded ||
        !setEquals(_correctWords, snapshot.correctWordIds) ||
        !setEquals(_plantedWords, snapshot.plantedWordIds) ||
        !setEquals(_repeatWords, snapshot.repeatWordIds);

    _correctWords
      ..clear()
      ..addAll(snapshot.correctWordIds);

    _plantedWords
      ..clear()
      ..addAll(snapshot.plantedWordIds);

    _repeatWords
      ..clear()
      ..addAll(snapshot.repeatWordIds);

    _isLoaded = true;

    if (changed) {
      notifyListeners();
    }
  }

  Future<bool> _mutate(
    Future<bool> Function(DatabaseExecutor executor) operation,
  ) {
    return _serialize(() async {
      try {
        final db = await UserDatabaseService.instance.database;

        final previousPlanted = {..._plantedWords};

        final result = await db.transaction((txn) async {
          final success = await operation(txn);

          final snapshot = await _repository.readProgress(txn);

          return (success: success, snapshot: snapshot);
        });

        _applySnapshot(result.snapshot);

        if (!setEquals(previousPlanted, _plantedWords)) {
          await WidgetService.updateGardenSafely();
        }

        return result.success;
      } catch (error) {
        debugPrint('Learning operation failed: $error');
        return false;
      }
    });
  }

  Future<bool> recordCorrectWord(String wordId) {
    return _mutate((executor) async {
      await _repository.recordCorrectWord(executor, wordId);

      return true;
    });
  }

  Future<bool> plantWord(String wordId) {
    return _mutate((executor) async {
      await _repository.plantWord(executor, wordId);

      return true;
    });
  }

  Future<bool> addToRepeat(String wordId) {
    return _mutate((executor) {
      return _repository.addToRepeat(executor, wordId);
    });
  }

  Future<bool> removeFromRepeat(String wordId) {
    return _mutate((executor) async {
      await _repository.removeFromRepeat(executor, wordId);

      return true;
    });
  }

  Future<bool> movePlantedWordToRepeat(String wordId) {
    return _mutate((executor) async {
      await _repository.movePlantedWordToRepeat(executor, wordId);

      return true;
    });
  }
}
