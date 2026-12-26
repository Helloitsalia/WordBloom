import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/models/vocabulary_word.dart';
import 'package:wordbloom/data/services/daily_word_service.dart';
import 'package:wordbloom/data/services/word_rotation_service.dart';

void main() {
  final words = List.generate(
    17,
    (index) => VocabularyWord(
      id: 'word_$index',
      word: 'word_$index',
      partOfSpeech: 'noun',
      cefrLevel: 'A1',
      definition: 'Test definition',
      example: 'Test example',
      categories: ['test'],
      collections: ['test'],
      reviewStatus: 'reviewed',
    ),
  );

  test('Free always uses 24-hour rotation', () {
    for (final interval in WordRotationInterval.values) {
      expect(
        WordRotationService.effectiveInterval(
          isPro: false,
          preferred: interval,
        ),
        WordRotationInterval.hours24,
      );
    }
  });

  test('Pro defaults to 12-hour rotation', () {
    expect(
      WordRotationService.effectiveInterval(isPro: true),
      WordRotationInterval.hours12,
    );
  });

  test('Pro respects every supported preference', () {
    for (final interval in WordRotationInterval.values) {
      expect(
        WordRotationService.effectiveInterval(isPro: true, preferred: interval),
        interval,
      );
    }
  });

  test('24-hour rotation preserves existing daily word', () {
    for (var day = 1; day <= 31; day++) {
      final date = DateTime(2026, 12, day, 15);

      expect(
        WordRotationService.select(
          words,
          interval: WordRotationInterval.hours24,
          date: date,
        ).id,
        DailyWordService.select(words, date: date).id,
      );
    }
  });

  for (final interval in WordRotationInterval.values) {
    group('${interval.hours}-hour rotation', () {
      final start = DateTime(2026, 12, 22);

      test('remains stable within the same slot', () {
        final end = DateTime(2026, 12, 22, interval.hours - 1, 59, 59);

        expect(
          WordRotationService.slotNumber(interval: interval, date: start),
          WordRotationService.slotNumber(interval: interval, date: end),
        );
      });

      test('advances at the exact slot boundary', () {
        final next = DateTime(2026, 12, 22, interval.hours);

        final firstSlot = WordRotationService.slotNumber(
          interval: interval,
          date: start,
        );

        final nextSlot = WordRotationService.slotNumber(
          interval: interval,
          date: next,
        );

        expect(nextSlot, firstSlot + 1);
      });

      test('cycles through all words before repeating', () {
        final selected = <String>[];

        for (var i = 0; i <= words.length; i++) {
          final date = DateTime(2026, 12, 22, i * interval.hours);

          selected.add(
            WordRotationService.select(
              words,
              interval: interval,
              date: date,
            ).id,
          );
        }

        expect(selected.take(words.length).toSet().length, words.length);

        expect(selected.last, selected.first);
      });

      test('advances correctly across midnight', () {
        final before = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2026, 12, 22, 23, 59, 59),
        );

        final after = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2026, 12, 23),
        );

        expect(after, before + 1);
      });

      test('calculates the next refresh boundary', () {
        expect(
          WordRotationService.nextRefresh(
            interval: interval,
            date: DateTime(2026, 12, 22, 0, 30),
          ),
          DateTime(2026, 12, 22, interval.hours),
        );
      });

      test('handles calendar year transition', () {
        final before = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2026, 12, 31, 23, 59),
        );

        final after = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2027, 1, 1),
        );

        expect(after, before + 1);
      });

      test('handles leap day transition', () {
        final before = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2028, 2, 29, 23, 59),
        );

        final after = WordRotationService.slotNumber(
          interval: interval,
          date: DateTime(2028, 3, 1),
        );

        expect(after, before + 1);
      });
    });
  }

  test('rejects empty vocabulary', () {
    expect(
      () =>
          WordRotationService.select([], interval: WordRotationInterval.hours3),
      throwsArgumentError,
    );
  });

  test('supports a single-word collection', () {
    expect(
      WordRotationService.select([
        words.first,
      ], interval: WordRotationInterval.hours3).id,
      words.first.id,
    );
  });

  test('preserves UTC when calculating next refresh', () {
    final result = WordRotationService.nextRefresh(
      interval: WordRotationInterval.hours3,
      date: DateTime.utc(2026, 12, 22, 23, 30),
    );

    expect(result, DateTime.utc(2026, 12, 23));
    expect(result.isUtc, isTrue);
  });
}
