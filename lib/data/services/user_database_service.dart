import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class UserDatabaseService {
  UserDatabaseService._();

  static final UserDatabaseService instance = UserDatabaseService._();

  static const String _databaseName = 'wordbloom_user.db';
  static const int _databaseVersion = 1;

  Future<Database>? _databaseFuture;

  Future<Database> get database {
    return _databaseFuture ??= _openWithRetry();
  }

  Future<Database> _openWithRetry() async {
    try {
      return await _openDatabase();
    } catch (_) {
      _databaseFuture = null;
      rethrow;
    }
  }

  Future<Database> _openDatabase() async {
    final databasePath = p.join(await getDatabasesPath(), _databaseName);

    return openDatabase(
      databasePath,
      version: _databaseVersion,
      onCreate: _createSchema,
    );
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE learning_progress (
        word_id TEXT PRIMARY KEY NOT NULL,
        status TEXT NOT NULL DEFAULT 'unlearned'
          CHECK (status IN ('unlearned', 'planted', 'repeat')),
        practiced_correctly INTEGER NOT NULL DEFAULT 0
          CHECK (practiced_correctly IN (0, 1))
      )
    ''');

    await db.execute('''
      CREATE TABLE saved_words (
        word_id TEXT PRIMARY KEY NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE leaf_balance (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        balance INTEGER NOT NULL DEFAULT 0
          CHECK (balance >= 0)
      )
    ''');

    await db.insert('leaf_balance', {'id': 1, 'balance': 0});

    await db.execute('''
      CREATE TABLE scored_words (
        activity_date TEXT NOT NULL,
        word_id TEXT NOT NULL,
        PRIMARY KEY (activity_date, word_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_practice (
        activity_date TEXT PRIMARY KEY NOT NULL,
        used_questions INTEGER NOT NULL DEFAULT 0
          CHECK (used_questions >= 0),
        bonus_questions INTEGER NOT NULL DEFAULT 0
          CHECK (bonus_questions >= 0)
      )
    ''');

    await db.execute('''
      CREATE TABLE activity_days (
        activity_date TEXT PRIMARY KEY NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_metadata (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_learning_status
      ON learning_progress(status)
    ''');
  }

  Future<void> initialize() async {
    await database;
  }
}
