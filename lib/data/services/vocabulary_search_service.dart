import '../models/vocabulary_word.dart';

class VocabularySearchService {
  const VocabularySearchService._();

  static List<VocabularyWord> search(
    Iterable<VocabularyWord> words, {
    String query = '',
    String level = 'All',
    bool includeDefinitions = true,
  }) {
    final normalizedQuery = query.trim().toLowerCase();

    final matches = <({VocabularyWord word, int rank})>[];

    for (final word in words) {
      if (level != 'All' && word.cefrLevel != level) {
        continue;
      }

      final rank = _rank(word, normalizedQuery, includeDefinitions);

      if (rank != null) {
        matches.add((word: word, rank: rank));
      }
    }

    matches.sort((a, b) {
      final rankComparison = a.rank.compareTo(b.rank);

      if (rankComparison != 0) {
        return rankComparison;
      }

      final wordComparison = a.word.word.toLowerCase().compareTo(
        b.word.word.toLowerCase(),
      );

      if (wordComparison != 0) {
        return wordComparison;
      }

      return a.word.id.compareTo(b.word.id);
    });

    return matches.map((match) => match.word).toList();
  }

  static int? _rank(
    VocabularyWord word,
    String query,
    bool includeDefinitions,
  ) {
    if (query.isEmpty) return 0;

    final text = word.word.trim().toLowerCase();

    if (text == query) return 0;
    if (text.startsWith(query)) return 1;
    if (text.contains(query)) return 2;

    if (includeDefinitions && word.definition.toLowerCase().contains(query)) {
      return 3;
    }

    return null;
  }
}
