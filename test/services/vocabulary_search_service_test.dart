import 'package:flutter_test/flutter_test.dart';

import 'package:wordbloom/data/models/vocabulary_word.dart';
import 'package:wordbloom/data/services/vocabulary_search_service.dart';

VocabularyWord makeWord(
  String id,
  String word, {
  String definition = '',
  String level = 'B2',
  String partOfSpeech = 'adjective',
}) {
  return VocabularyWord(
    id: id,
    word: word,
    partOfSpeech: partOfSpeech,
    cefrLevel: level,
    definition: definition,
    example: '',
    categories: const [],
    reviewStatus: 'needs_review',
  );
}

void main() {
  final words = [
    makeWord('1', 'average', definition: 'Normal or typical.'),
    makeWord('2', 'typical', level: 'A2'),
    makeWord('3', 'typically'),
    makeWord('4', 'atypical'),
    makeWord('5', 'characteristic', definition: 'A typical feature.'),
    makeWord('6', 'banana', level: 'A1'),
  ];

  List<String> search({
    String query = '',
    String level = 'All',
    bool includeDefinitions = true,
  }) {
    return VocabularySearchService.search(
      words,
      query: query,
      level: level,
      includeDefinitions: includeDefinitions,
    ).map((word) => word.id).toList();
  }

  group('VocabularySearchService', () {
    test('exact match appears first', () {
      expect(search(query: 'typical').first, '2');
    });

    test('prefix matches precede substring matches', () {
      expect(search(query: 'typical'), ['2', '3', '4', '1', '5']);
    });

    test('definition matches appear after word matches', () {
      expect(search(query: 'typical').sublist(3), ['1', '5']);
    });

    test('search is case insensitive', () {
      expect(search(query: 'TYPICAL'), search(query: 'typical'));
    });

    test('search trims surrounding whitespace', () {
      expect(search(query: '  typical  '), search(query: 'typical'));
    });

    test('empty query returns alphabetical results', () {
      expect(search(), ['4', '1', '6', '5', '2', '3']);
    });

    test('whitespace-only query behaves like empty query', () {
      expect(search(query: '   '), search());
    });

    test('CEFR filter applies to search results', () {
      expect(search(query: 'typical', level: 'A2'), ['2']);
    });

    test('CEFR filter works without search query', () {
      expect(search(level: 'A1'), ['6']);
    });

    test('Garden search can exclude definition matches', () {
      expect(search(query: 'typical', includeDefinitions: false), [
        '2',
        '3',
        '4',
      ]);
    });

    test('unmatched query returns an empty list', () {
      expect(search(query: 'xyz123'), isEmpty);
    });

    test('different meanings retain their independent IDs', () {
      final entries = [
        makeWord('noun', 'characteristic', partOfSpeech: 'noun'),
        makeWord('adjective', 'characteristic'),
      ];

      final result = VocabularySearchService.search(
        entries,
        query: 'characteristic',
      );

      expect(result.map((word) => word.id).toList(), ['adjective', 'noun']);

      expect(entries.first.id, 'noun');
    });
  });
}
