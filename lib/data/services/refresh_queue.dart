import 'dart:async';

class RefreshQueue {
  RefreshQueue({required this.refresh});

  final Future<bool> Function() refresh;

  Completer<bool>? _pending;
  bool _requested = false;

  Future<bool> request() {
    _requested = true;

    final existing = _pending;

    if (existing != null) {
      return existing.future;
    }

    final completion = Completer<bool>();
    _pending = completion;

    unawaited(_drain(completion));

    return completion.future;
  }

  Future<void> _drain(Completer<bool> completion) async {
    var success = true;

    try {
      while (_requested) {
        _requested = false;
        success = await refresh();
      }

      _pending = null;
      completion.complete(success);
    } catch (error, stackTrace) {
      _requested = false;
      _pending = null;
      completion.completeError(error, stackTrace);
    }
  }
}
