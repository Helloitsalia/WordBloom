import '../models/vocabulary_word.dart';

class DailyWordService {
  DailyWordService._();

  static int dayNumber({DateTime? date}) {
    final today = date ?? DateTime.now();

    return DateTime.utc(
          today.year,
          today.month,
          today.day,
        ).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  static VocabularyWord select(List<VocabularyWord> words, {DateTime? date}) {
    if (words.isEmpty) {
      throw ArgumentError('Vocabulary words must not be empty.');
    }

    return words[dayNumber(date: date) % words.length];
  }
}
