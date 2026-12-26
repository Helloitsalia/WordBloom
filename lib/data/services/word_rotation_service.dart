import '../models/vocabulary_word.dart';
import 'daily_word_service.dart';

enum WordRotationInterval {
  hours24(24),
  hours12(12),
  hours6(6),
  hours3(3);

  const WordRotationInterval(this.hours);

  final int hours;

  int get wordsPerDay => 24 ~/ hours;
}

class WordRotationService {
  WordRotationService._();

  static const freeInterval = WordRotationInterval.hours24;

  static const defaultProInterval = WordRotationInterval.hours12;

  static WordRotationInterval effectiveInterval({
    required bool isPro,
    WordRotationInterval? preferred,
  }) {
    if (!isPro) {
      return freeInterval;
    }

    return preferred ?? defaultProInterval;
  }

  static int slotNumber({
    required WordRotationInterval interval,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();

    final day = DailyWordService.dayNumber(date: now);

    final slotWithinDay = now.hour ~/ interval.hours;

    return day * interval.wordsPerDay + slotWithinDay;
  }

  static VocabularyWord select(
    List<VocabularyWord> words, {
    required WordRotationInterval interval,
    DateTime? date,
  }) {
    if (words.isEmpty) {
      throw ArgumentError('Vocabulary words must not be empty.');
    }

    final slot = slotNumber(interval: interval, date: date);

    return words[slot % words.length];
  }

  static DateTime nextRefresh({
    required WordRotationInterval interval,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();

    final nextHour = ((now.hour ~/ interval.hours) + 1) * interval.hours;

    return now.isUtc
        ? DateTime.utc(now.year, now.month, now.day, nextHour)
        : DateTime(now.year, now.month, now.day, nextHour);
  }
}
