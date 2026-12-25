import 'package:sqflite/sqflite.dart';

import '../../data/services/user_database_service.dart';

class SavedWordsRepository {
  SavedWordsRepository._({this._database});

  factory SavedWordsRepository.forTesting({required Database database}) {
    return SavedWordsRepository._(database: database);
  }

  static final SavedWordsRepository instance = SavedWordsRepository._();

  final Database? _database;

  Future<Database> _getDatabase() async {
    return _database ?? await UserDatabaseService.instance.database;
  }

  Future<Set<String>> loadSavedIds() async {
    final db = await _getDatabase();

    final rows = await db.query('saved_words', columns: ['word_id']);

    return rows.map((row) => row['word_id'] as String).toSet();
  }

  Future<Set<String>> toggleSaved(String wordId) async {
    if (wordId.trim().isEmpty) {
      throw ArgumentError('Word ID cannot be empty.');
    }

    final db = await _getDatabase();

    return db.transaction((txn) async {
      final deleted = await txn.delete(
        'saved_words',
        where: 'word_id = ?',
        whereArgs: [wordId],
      );

      if (deleted == 0) {
        await txn.insert('saved_words', {'word_id': wordId});
      }

      final rows = await txn.query('saved_words', columns: ['word_id']);

      return rows.map((row) => row['word_id'] as String).toSet();
    });
  }
}
