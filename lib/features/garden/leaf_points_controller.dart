import 'package:flutter/foundation.dart';

import '../practice/practice_repository.dart';
import 'leaf_points_repository.dart';

class LeafPointsController extends ChangeNotifier {
  LeafPointsController._();

  static final LeafPointsController instance = LeafPointsController._();

  final LeafPointsRepository _repository = LeafPointsRepository.instance;

  int _balance = 0;
  bool _isLoaded = false;

  final Set<String> _scoredQuestions = {};

  Future<void> _pendingOperation = Future<void>.value();

  int get balance => _balance;
  bool get isLoaded => _isLoaded;

  Future<void> _serialize(Future<void> Function() operation) {
    final result = _pendingOperation.then((_) => operation());

    _pendingOperation = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  Future<void> load() {
    return _serialize(() async {
      if (_isLoaded) return;
      await _readSnapshot();
    });
  }

  Future<void> refresh() {
    return _serialize(_readSnapshot);
  }

  Future<void> _readSnapshot() async {
    final snapshot = await _repository.loadPoints();

    final changed =
        !_isLoaded ||
        _balance != snapshot.balance ||
        !setEquals(_scoredQuestions, snapshot.scoredQuestions);

    _balance = snapshot.balance;

    _scoredQuestions
      ..clear()
      ..addAll(snapshot.scoredQuestions);

    _isLoaded = true;

    if (changed) {
      notifyListeners();
    }
  }

  bool hasScoredToday(String wordId) {
    final date = PracticeRepository.dateKey();

    return _scoredQuestions.contains('$date:$wordId');
  }

  bool hasUnscoredWordsToday(Iterable<String> wordIds) {
    return wordIds.any((id) => !hasScoredToday(id));
  }
}
