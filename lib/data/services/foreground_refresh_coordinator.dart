import 'dart:async';

import 'package:flutter/foundation.dart';

class ForegroundRefreshCoordinator {
  ForegroundRefreshCoordinator({
    required this.checkCalendar,
    required this.refresh,
    this.interval = const Duration(minutes: 1),
  });

  final bool Function() checkCalendar;
  final Future<bool> Function() refresh;
  final Duration interval;

  Timer? _timer;

  bool _refreshNeeded = false;
  bool _refreshing = false;
  bool _disposed = false;

  void start({bool forceRefresh = false}) {
    if (_disposed) return;

    _timer?.cancel();

    _timer = Timer.periodic(interval, (_) => _check());

    _check(forceRefresh: forceRefresh);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _check({bool forceRefresh = false}) {
    if (_disposed) return;

    final changed = checkCalendar();

    if (changed || forceRefresh) {
      _refreshNeeded = true;
    }

    if (_refreshNeeded && !_refreshing) {
      unawaited(_runRefresh());
    }
  }

  Future<void> _runRefresh() async {
    _refreshing = true;
    _refreshNeeded = false;

    try {
      final success = await refresh();

      if (!success) {
        _refreshNeeded = true;
        debugPrint('Foreground refresh completed with errors.');
      }
    } catch (error) {
      _refreshNeeded = true;
      debugPrint('Foreground refresh failed: $error');
    } finally {
      _refreshing = false;
    }
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}
