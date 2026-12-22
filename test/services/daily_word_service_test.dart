import 'package:flutter_test/flutter_test.dart';
import 'package:wordbloom/data/models/vocabulary_word.dart';
import 'package:wordbloom/data/services/daily_word_service.dart';

void main() {
  VocabularyWord makeWord(String id) {
    return VocabularyWord(
      id: id,
      word: id,
      partOfSpeech: 'noun',
      cefrLevel: 'A1',
      definition: 'Test definition',
      example: 'Test example',
      categories: ['test'],
      collections: ['test'],
      reviewStatus: 'reviewed',
    );
  }

  final words = List.generate(10, (index) => makeWord('word_$index'));

  test('returns the same word throughout a calendar day', () {
    final morning = DailyWordService.select(
      words,
      date: DateTime(2026, 12, 22, 0, 0),
    );

    final evening = DailyWordService.select(
      words,
      date: DateTime(2026, 12, 22, 23, 59, 59),
    );

    expect(morning.id, evening.id);
  });

  test('advances to the next word after midnight', () {
    final today = DailyWordService.select(
      words,
      date: DateTime(2026, 12, 22, 23, 59),
    );

    final tomorrow = DailyWordService.select(
      words,
      date: DateTime(2026, 12, 23),
    );

    final index = words.indexOf(today);

    expect(tomorrow.id, words[(index + 1) % words.length].id);
  });

  test('rotates through every word before repeating', () {
    final selectedIds = <String>{};

    for (var day = 0; day < words.length; day++) {
      final word = DailyWordService.select(
        words,
        date: DateTime(2026, 12, 22 + day),
      );

      selectedIds.add(word.id);
    }

    expect(selectedIds.length, words.length);

    final first = DailyWordService.select(words, date: DateTime(2026, 12, 22));

    final repeated = DailyWordService.select(
      words,
      date: DateTime(2026, 12, 22 + words.length),
    );

    expect(repeated.id, first.id);
  });

  test('handles calendar year transitions', () {
    final december = DailyWordService.dayNumber(date: DateTime(2026, 12, 31));

    final january = DailyWordService.dayNumber(date: DateTime(2027, 1, 1));

    expect(january - december, 1);
  });

  test('handles leap days correctly', () {
    final february = DailyWordService.dayNumber(date: DateTime(2028, 2, 28));

    final march = DailyWordService.dayNumber(date: DateTime(2028, 3, 1));

    expect(march - february, 2);
  });

  test('supports a collection containing only one word', () {
    final word = makeWord('only_word');

    for (var day = 1; day <= 10; day++) {
      expect(
        DailyWordService.select([word], date: DateTime(2026, 12, day)).id,
        word.id,
      );
    }
  });

  test('rejects an empty vocabulary collection', () {
    expect(
      () => DailyWordService.select([], date: DateTime(2026, 12, 22)),
      throwsArgumentError,
    );
  });
}
