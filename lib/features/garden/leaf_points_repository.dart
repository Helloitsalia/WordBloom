import '../../data/services/user_database_service.dart';

class LeafPointsSnapshot {
  LeafPointsSnapshot({
    required this.balance,
    required Set<String> scoredQuestions,
  }) : scoredQuestions = Set<String>.unmodifiable(scoredQuestions);

  final int balance;
  final Set<String> scoredQuestions;
}

class LeafPointsRepository {
  LeafPointsRepository._();

  static final LeafPointsRepository instance = LeafPointsRepository._();

  Future<LeafPointsSnapshot> loadPoints() async {
    final db = await UserDatabaseService.instance.database;

    return db.transaction((txn) async {
      final balanceRows = await txn.query(
        'leaf_balance',
        columns: ['balance'],
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );

      if (balanceRows.length != 1) {
        throw StateError('Leaf balance record is missing.');
      }

      final balance = balanceRows.first['balance'] as int;

      final scoredRows = await txn.query(
        'scored_words',
        columns: ['activity_date', 'word_id'],
      );

      final scoredQuestions = scoredRows.map((row) {
        final date = row['activity_date'] as String;
        final wordId = row['word_id'] as String;

        return '$date:$wordId';
      }).toSet();

      return LeafPointsSnapshot(
        balance: balance,
        scoredQuestions: scoredQuestions,
      );
    });
  }
}
