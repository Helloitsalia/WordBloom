import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedWordsController extends ChangeNotifier {
  SavedWordsController._();

  static final SavedWordsController instance = SavedWordsController._();

  static const String _storageKey = 'wordbloom_saved_word_ids';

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
    final prefs = await SharedPreferences.getInstance();

    _savedIds
      ..clear()
      ..addAll(prefs.getStringList(_storageKey) ?? []);

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> toggleSaved(String wordId) {
    _pendingOperation = _pendingOperation.then((_) => _toggleSaved(wordId));

    return _pendingOperation;
  }

  Future<void> _toggleSaved(String wordId) async {
    try {
      await loadSavedWords();

      final updatedIds = {..._savedIds};

      if (!updatedIds.remove(wordId)) {
        updatedIds.add(wordId);
      }

      final prefs = await SharedPreferences.getInstance();

      final saved = await prefs.setStringList(_storageKey, updatedIds.toList());

      if (!saved) {
        throw StateError('Could not save bookmarks.');
      }

      _savedIds
        ..clear()
        ..addAll(updatedIds);

      notifyListeners();
    } catch (error) {
      debugPrint('Could not save bookmarks: $error');
    }
  }
}
