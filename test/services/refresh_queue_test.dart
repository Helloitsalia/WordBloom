import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/services/refresh_queue.dart';

void main() {
  group('RefreshQueue', () {
    test('runs a single refresh', () async {
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;
          return true;
        },
      );

      expect(await queue.request(), isTrue);
      expect(calls, 1);
    });

    test('queues another refresh during active work', () async {
      final gate = Completer<bool>();
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;

          if (calls == 1) {
            return gate.future;
          }

          return true;
        },
      );

      final first = queue.request();
      final second = queue.request();

      expect(calls, 1);

      gate.complete(true);

      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(calls, 2);
    });

    test('combines multiple pending requests', () async {
      final gate = Completer<bool>();
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;

          if (calls == 1) {
            return gate.future;
          }

          return true;
        },
      );

      final requests = List.generate(20, (_) => queue.request());

      gate.complete(true);

      final results = await Future.wait(requests);

      expect(results, everyElement(isTrue));
      expect(calls, 2);
    });

    test('final refresh reads latest preference', () async {
      final gate = Completer<bool>();
      final observed = <int>[];

      var frequency = 12;

      final queue = RefreshQueue(
        refresh: () async {
          observed.add(frequency);

          if (observed.length == 1) {
            return gate.future;
          }

          return true;
        },
      );

      final first = queue.request();

      frequency = 6;
      final second = queue.request();

      frequency = 3;
      final third = queue.request();

      gate.complete(true);

      await Future.wait([first, second, third]);

      expect(observed, [12, 3]);
    });

    test('refresh operations never overlap', () async {
      final gate = Completer<void>();

      var active = 0;
      var maximumActive = 0;

      final queue = RefreshQueue(
        refresh: () async {
          active++;

          if (active > maximumActive) {
            maximumActive = active;
          }

          await gate.future;

          active--;
          return true;
        },
      );

      final first = queue.request();
      final second = queue.request();

      gate.complete();

      await Future.wait([first, second]);

      expect(maximumActive, 1);
      expect(active, 0);
    });

    test('returns failure when refresh returns false', () async {
      final queue = RefreshQueue(refresh: () async => false);

      expect(await queue.request(), isFalse);
    });

    test('can recover after a failed refresh', () async {
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;
          return calls > 1;
        },
      );

      expect(await queue.request(), isFalse);
      expect(await queue.request(), isTrue);
      expect(calls, 2);
    });

    test('can recover after a refresh exception', () async {
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;

          if (calls == 1) {
            throw StateError('Simulated refresh exception');
          }

          return true;
        },
      );

      await expectLater(queue.request(), throwsA(isA<StateError>()));

      expect(await queue.request(), isTrue);
      expect(calls, 2);
    });

    test('returns the final queued refresh result', () async {
      final gate = Completer<bool>();
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;

          if (calls == 1) {
            return gate.future;
          }

          return true;
        },
      );

      final first = queue.request();
      final second = queue.request();

      gate.complete(false);

      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(calls, 2);
    });

    test('accepts new requests immediately after completion', () async {
      var calls = 0;

      final queue = RefreshQueue(
        refresh: () async {
          calls++;
          return true;
        },
      );

      for (var i = 0; i < 10; i++) {
        expect(await queue.request(), isTrue);
      }

      expect(calls, 10);
    });
  });
}
