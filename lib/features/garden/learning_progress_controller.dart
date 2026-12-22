import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/services/widget_service.dart';

class LearningProgressController extends ChangeNotifier {
  LearningProgressController._();

  static final LearningProgressController instance =
      LearningProgressController._();

  static const String _correctWordsKey = 'wordbloom_correctly_practiced_words';

  static const String _plantedWordsKey = 'wordbloom_planted_words';

  static const String _repeatWordsKey = 'wordbloom_repeat_words';

  final Set<String> _correctWords = {};
  final Set<String> _plantedWords = {};
  final Set<String> _repeatWords = {};

  bool _isLoaded = false;
  Future<void>? _loading;
  Future<void> _pendingOperation = Future<void>.value();

  bool get isLoaded => _isLoaded;

  int get correctlyPracticedCount => _correctWords.length;

  bool hasPracticedCorrectly(String wordId) => _correctWords.contains(wordId);

  int get learnedWordsCount => _plantedWords.length;

  bool isPlanted(String wordId) => _plantedWords.contains(wordId);

  int get repeatWordsCount => _repeatWords.length;

  bool isInRepeat(String wordId) => _repeatWords.contains(wordId);

  Set<String> get repeatWordIds => Set.unmodifiable(_repeatWords);

  Future<void> load() async {
    if (_isLoaded) return;

    final loading = _loading ??= _load();

    try {
      await loading;
    } finally {
      if (identical(_loading, loading)) {
        _loading = null;
      }
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();

    final correct = (prefs.getStringList(_correctWordsKey) ?? []).toSet();

    final planted = (prefs.getStringList(_plantedWordsKey) ?? []).toSet();

    final repeat = (prefs.getStringList(_repeatWordsKey) ?? []).toSet();

    // Recover overlapping collections.
    // Preserve planted status when the previous intent is unknown.
    final overlap = planted.intersection(repeat);

    if (overlap.isNotEmpty) {
      repeat.removeAll(overlap);
      await _saveList(prefs, _repeatWordsKey, repeat);
    }

    _correctWords
      ..clear()
      ..addAll(correct);

    _plantedWords
      ..clear()
      ..addAll(planted);

    _repeatWords
      ..clear()
      ..addAll(repeat);

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _saveList(
    SharedPreferences prefs,
    String key,
    Set<String> values,
  ) async {
    final saved = await prefs.setStringList(key, values.toList());

    if (!saved) {
      throw StateError('Could not save $key.');
    }
  }

  Future<bool> _enqueue(Future<bool> Function() operation) {
    final result = _pendingOperation.then<bool>((_) async {
      try {
        await load();
        return await operation();
      } catch (error) {
        debugPrint('Learning operation failed: $error');
        return false;
      }
    });

    _pendingOperation = result.then<void>((_) {});

    return result;
  }

  Future<bool> recordCorrectWord(String wordId) {
    return _enqueue(() async {
      if (_correctWords.contains(wordId)) return true;

      final updated = {..._correctWords, wordId};

      final prefs = await SharedPreferences.getInstance();

      await _saveList(prefs, _correctWordsKey, updated);

      _correctWords
        ..clear()
        ..addAll(updated);

      notifyListeners();
      return true;
    });
  }

  Future<bool> plantWord(String wordId) {
    return _enqueue(() async {
      final planted = {..._plantedWords, wordId};
      final repeat = {..._repeatWords}..remove(wordId);

      return _saveCollections(planted: planted, repeat: repeat, planting: true);
    });
  }

  Future<bool> addToRepeat(String wordId) {
    return _enqueue(() async {
      if (_plantedWords.contains(wordId)) return false;
      if (_repeatWords.contains(wordId)) return true;

      return _saveCollections(
        planted: {..._plantedWords},
        repeat: {..._repeatWords, wordId},
        planting: false,
      );
    });
  }

  Future<bool> removeFromRepeat(String wordId) {
    return _enqueue(() async {
      if (!_repeatWords.contains(wordId)) return true;

      return _saveCollections(
        planted: {..._plantedWords},
        repeat: {..._repeatWords}..remove(wordId),
        planting: false,
      );
    });
  }

  Future<bool> movePlantedWordToRepeat(String wordId) {
    return _enqueue(() async {
      return _saveCollections(
        planted: {..._plantedWords}..remove(wordId),
        repeat: {..._repeatWords, wordId},
        planting: false,
      );
    });
  }

  Future<bool> _saveCollections({
    required Set<String> planted,
    required Set<String> repeat,
    required bool planting,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final oldPlanted = {..._plantedWords};
    final oldRepeat = {..._repeatWords};

    final plantedChanged = !setEquals(oldPlanted, planted);
    final repeatChanged = !setEquals(oldRepeat, repeat);

    if (!plantedChanged && !repeatChanged) return true;

    try {
      if (planting) {
        if (plantedChanged) {
          await _saveList(prefs, _plantedWordsKey, planted);
        }

        if (repeatChanged) {
          await _saveList(prefs, _repeatWordsKey, repeat);
        }
      } else {
        if (repeatChanged) {
          await _saveList(prefs, _repeatWordsKey, repeat);
        }

        if (plantedChanged) {
          await _saveList(prefs, _plantedWordsKey, planted);
        }
      }
    } catch (error) {
      debugPrint('Collection save failed: $error');

      try {
        await _saveList(prefs, _plantedWordsKey, oldPlanted);
        await _saveList(prefs, _repeatWordsKey, oldRepeat);
      } catch (rollbackError) {
        debugPrint('Collection recovery failed: $rollbackError');
        _isLoaded = false;
        await prefs.reload();
        await load();
        await WidgetService.updateGardenSafely();
      }

      return false;
    }

    _plantedWords
      ..clear()
      ..addAll(planted);

    _repeatWords
      ..clear()
      ..addAll(repeat);

    notifyListeners();

    if (plantedChanged) {
      await WidgetService.updateGardenSafely();
    }

    return true;
  }
}
