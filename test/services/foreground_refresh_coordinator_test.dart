import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/services/foreground_refresh_coordinator.dart';

void main() {
  group('ForegroundRefreshCoordinator', () {
    const interval = Duration(minutes: 1);

    late ForegroundRefreshCoordinator coordinator;
    late bool calendarChanged;
    late int calendarChecks;
    late int refreshCalls;
    late Future<bool> Function() refreshBehavior;

    setUp(() {
      calendarChanged = false;
      calendarChecks = 0;
      refreshCalls = 0;

      refreshBehavior = () async => true;

      coordinator = ForegroundRefreshCoordinator(
        interval: interval,
        checkCalendar: () {
          calendarChecks++;

          final changed = calendarChanged;
          calendarChanged = false;

          return changed;
        },
        refresh: () {
          refreshCalls++;
          return refreshBehavior();
        },
      );
    });

    tearDown(() {
      coordinator.dispose();
    });

    testWidgets('same day does not trigger refresh', (tester) async {
      coordinator.start();

      await tester.pump(interval);
      await tester.pump(interval);

      expect(calendarChecks, 3);
      expect(refreshCalls, 0);

      coordinator.dispose();
    });

    testWidgets('calendar change triggers refresh', (tester) async {
      coordinator.start();

      calendarChanged = true;

      await tester.pump(interval);

      expect(refreshCalls, 1);

      await tester.pump(interval);

      expect(refreshCalls, 1);

      coordinator.dispose();
    });

    testWidgets('resume forces immediate refresh', (tester) async {
      coordinator.start(forceRefresh: true);

      await tester.pump();

      expect(refreshCalls, 1);

      coordinator.dispose();
    });

    testWidgets('stop prevents background polling', (tester) async {
      coordinator.start();

      final checksBeforeStop = calendarChecks;

      coordinator.stop();

      calendarChanged = true;

      await tester.pump(const Duration(minutes: 5));

      expect(calendarChecks, checksBeforeStop);
      expect(refreshCalls, 0);

      coordinator.dispose();
    });

    testWidgets('resume restarts polling without duplicate timers', (
      tester,
    ) async {
      coordinator.start();
      coordinator.stop();

      coordinator.start(forceRefresh: true);

      await tester.pump();

      expect(refreshCalls, 1);

      coordinator.start();

      final checksBeforeTick = calendarChecks;

      await tester.pump(interval);

      expect(calendarChecks, checksBeforeTick + 1);
      expect(refreshCalls, 1);

      coordinator.dispose();
    });

    testWidgets('refresh operations never overlap', (tester) async {
      final pending = Completer<bool>();

      refreshBehavior = () => pending.future;

      coordinator.start(forceRefresh: true);

      await tester.pump();

      calendarChanged = true;

      await tester.pump(interval);
      await tester.pump(interval);

      expect(refreshCalls, 1);

      pending.complete(true);

      await tester.pump();

      coordinator.dispose();
    });

    testWidgets('failed refresh is retried', (tester) async {
      refreshBehavior = () async => false;

      coordinator.start(forceRefresh: true);

      await tester.pump();

      expect(refreshCalls, 1);

      refreshBehavior = () async => true;

      await tester.pump(interval);

      expect(refreshCalls, 2);

      await tester.pump(interval);

      expect(refreshCalls, 2);

      coordinator.dispose();
    });

    testWidgets('refresh exception is retried', (tester) async {
      refreshBehavior = () async {
        throw StateError('Simulated refresh failure');
      };

      coordinator.start(forceRefresh: true);

      await tester.pump();

      expect(refreshCalls, 1);

      refreshBehavior = () async => true;

      await tester.pump(interval);

      expect(refreshCalls, 2);

      await tester.pump(interval);

      expect(refreshCalls, 2);

      coordinator.dispose();
    });

    testWidgets('preserves refresh request during active refresh', (
      tester,
    ) async {
      final pending = Completer<bool>();

      refreshBehavior = () => pending.future;

      coordinator.start(forceRefresh: true);

      await tester.pump();

      calendarChanged = true;

      await tester.pump(interval);

      expect(refreshCalls, 1);

      pending.complete(true);

      await tester.pump();

      refreshBehavior = () async => true;

      await tester.pump(interval);

      expect(refreshCalls, 2);

      await tester.pump(interval);

      expect(refreshCalls, 2);

      coordinator.dispose();
    });

    testWidgets('dispose permanently cancels polling', (tester) async {
      coordinator.start();

      coordinator.dispose();

      final checksBeforeDispose = calendarChecks;

      calendarChanged = true;

      coordinator.start(forceRefresh: true);

      await tester.pump(const Duration(minutes: 5));

      expect(calendarChecks, checksBeforeDispose);
      expect(refreshCalls, 0);
    });
  });
}
