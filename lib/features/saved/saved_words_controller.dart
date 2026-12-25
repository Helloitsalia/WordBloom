import 'package:flutter/foundation.dart';

import 'saved_words_repository.dart';

enum SavedWordOperationResult { success, alreadyPending, failed }

class SavedWordsController extends ChangeNotifier {
  SavedWordsController._(this._repository);

  factory SavedWordsController.forTesting({
    required SavedWordsRepository repository,
  }) {
    return SavedWordsController._(repository);
  }

  static final SavedWordsController instance = SavedWordsController._(
    SavedWordsRepository.instance,
  );

  final SavedWordsRepository _repository;

  final Set<String> _savedIds = {};
  final Set<String> _pendingIds = {};

  bool _isLoaded = false;
  Future<void>? _loading;
  Future<void> _pendingOperation = Future<void>.value();

  bool get isLoaded => _isLoaded;

  bool isSaved(String wordId) {
    return _savedIds.contains(wordId);
  }

  bool isPending(String wordId) {
    return _pendingIds.contains(wordId);
  }

  int get savedCount => _savedIds.length;

  Set<String> get savedIds => Set.unmodifiable(_savedIds);

  Future<void> loadSavedWords() async {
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
    final ids = await _repository.loadSavedIds();

    _applySnapshot(ids);
  }

  void _applySnapshot(Set<String> ids) {
    final changed = !_isLoaded || !setEquals(_savedIds, ids);

    _savedIds
      ..clear()
      ..addAll(ids);

    _isLoaded = true;

    if (changed) {
      notifyListeners();
    }
  }

  Future<SavedWordOperationResult> toggleSaved(String wordId) {
    if (wordId.trim().isEmpty) {
      return Future.value(SavedWordOperationResult.failed);
    }

    if (!_pendingIds.add(wordId)) {
      return Future.value(SavedWordOperationResult.alreadyPending);
    }

    final operation = _pendingOperation.then((_) => _toggleSaved(wordId));

    _pendingOperation = operation.then<void>((_) {});

    notifyListeners();

    return operation;
  }

  Future<SavedWordOperationResult> _toggleSaved(String wordId) async {
    try {
      await loadSavedWords();

      final updatedIds = await _repository.toggleSaved(wordId);

      _applySnapshot(updatedIds);

      return SavedWordOperationResult.success;
    } catch (error) {
      debugPrint('Could not save bookmarks: $error');

      return SavedWordOperationResult.failed;
    } finally {
      _pendingIds.remove(wordId);
      notifyListeners();
    }
  }
}
