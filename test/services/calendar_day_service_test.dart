import 'package:flutter_test/flutter_test.dart';

import 'package:wordbloom/data/services/calendar_day_service.dart';
import 'package:wordbloom/data/services/daily_word_service.dart';

void main() {
  group('CalendarDayService', () {
    setUp(() {
      CalendarDayService.checkForChange(date: DateTime(2026, 12, 22));
    });

    tearDown(() {
      CalendarDayService.checkForChange();
    });

    test('stores the current calendar day', () {
      expect(
        CalendarDayService.changes.value,
        DailyWordService.dayNumber(date: DateTime(2026, 12, 22)),
      );
    });

    test('does not refresh during the same calendar day', () {
      expect(
        CalendarDayService.checkForChange(
          date: DateTime(2026, 12, 22, 23, 59, 59),
        ),
        isFalse,
      );
    });

    test('detects midnight transition', () {
      expect(
        CalendarDayService.checkForChange(date: DateTime(2026, 12, 23)),
        isTrue,
      );

      expect(
        CalendarDayService.changes.value,
        DailyWordService.dayNumber(date: DateTime(2026, 12, 23)),
      );
    });

    test('notifies listeners exactly once per date change', () {
      var notifications = 0;

      void listener() {
        notifications++;
      }

      CalendarDayService.changes.addListener(listener);

      try {
        CalendarDayService.checkForChange(date: DateTime(2026, 12, 22, 12));

        expect(notifications, 0);

        CalendarDayService.checkForChange(date: DateTime(2026, 12, 23));

        expect(notifications, 1);

        CalendarDayService.checkForChange(date: DateTime(2026, 12, 23, 18));

        expect(notifications, 1);
      } finally {
        CalendarDayService.changes.removeListener(listener);
      }
    });

    test('detects multiple skipped calendar days', () {
      expect(
        CalendarDayService.checkForChange(date: DateTime(2026, 12, 28)),
        isTrue,
      );

      expect(
        CalendarDayService.changes.value,
        DailyWordService.dayNumber(date: DateTime(2026, 12, 28)),
      );
    });

    test('detects backward calendar changes', () {
      expect(
        CalendarDayService.checkForChange(date: DateTime(2026, 12, 21)),
        isTrue,
      );
    });

    test('handles year transitions', () {
      CalendarDayService.checkForChange(date: DateTime(2026, 12, 31, 23, 59));

      expect(
        CalendarDayService.checkForChange(date: DateTime(2027, 1, 1)),
        isTrue,
      );
    });

    test('handles leap day transitions', () {
      CalendarDayService.checkForChange(date: DateTime(2028, 2, 28));

      expect(
        CalendarDayService.checkForChange(date: DateTime(2028, 2, 29)),
        isTrue,
      );

      expect(
        CalendarDayService.checkForChange(date: DateTime(2028, 3, 1)),
        isTrue,
      );
    });
  });
}
