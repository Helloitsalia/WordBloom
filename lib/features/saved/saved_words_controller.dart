import 'package:flutter/foundation.dart';

import 'saved_words_repository.dart';

class SavedWordsController extends ChangeNotifier {
  SavedWordsController._();

  static final SavedWordsController instance = SavedWordsController._();

  final SavedWordsRepository _repository = SavedWordsRepository.instance;

  final Set<String> _savedIds = {};

  bool _isLoaded = false;
  Future<void>? _loading;
  Future<void> _pendingOperation = Future<void>.value();

  bool get isLoaded => _isLoaded;

  bool isSaved(String wordId) {
    return _savedIds.contains(wordId);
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

  Future<void> toggleSaved(String wordId) {
    _pendingOperation = _pendingOperation.then((_) => _toggleSaved(wordId));

    return _pendingOperation;
  }

  Future<void> _toggleSaved(String wordId) async {
    try {
      await loadSavedWords();

      final updatedIds = await _repository.toggleSaved(wordId);

      _applySnapshot(updatedIds);
    } catch (error) {
      debugPrint('Could not save bookmarks: $error');
    }
  }
}
