import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class UserDatabaseService {
  UserDatabaseService._({this._factory, this._databasePath});

  factory UserDatabaseService.forTesting({
    required DatabaseFactory factory,
    required String databasePath,
  }) {
    return UserDatabaseService._(factory: factory, databasePath: databasePath);
  }

  final DatabaseFactory? _factory;
  final String? _databasePath;

  static final UserDatabaseService instance = UserDatabaseService._();

  static const String _databaseName = 'wordbloom_user.db';
  static const int _databaseVersion = 3;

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
    final factory = _factory ?? databaseFactory;

    final databasePath =
        _databasePath ??
        p.join(await factory.getDatabasesPath(), _databaseName);

    return factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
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

    await _createVersion2Schema(db);
    await _createVersion3Schema(db);
  }

  Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createVersion2Schema(db);
    }

    if (oldVersion < 3) {
      await _createVersion3Schema(db);
    }
  }

  Future<void> _createVersion2Schema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS practice_submissions (
        submission_id TEXT PRIMARY KEY NOT NULL,
        activity_date TEXT NOT NULL,
        word_id TEXT NOT NULL,
        is_correct INTEGER NOT NULL
          CHECK (is_correct IN (0, 1)),
        newly_scored INTEGER NOT NULL
          CHECK (newly_scored IN (0, 1)),
        leaf_delta INTEGER NOT NULL
          CHECK (leaf_delta BETWEEN -1 AND 1),
        balance_after INTEGER NOT NULL
          CHECK (balance_after >= 0),
        used_questions_after INTEGER NOT NULL
          CHECK (used_questions_after >= 0),
        bonus_questions INTEGER NOT NULL
          CHECK (bonus_questions >= 0)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_submissions_date
      ON practice_submissions(activity_date)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS streak_checkpoint (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        last_activity_date TEXT,
        consecutive_days INTEGER NOT NULL DEFAULT 0
          CHECK (consecutive_days >= 0)
      )
    ''');

    await db.insert('streak_checkpoint', {
      'id': 1,
      'last_activity_date': null,
      'consecutive_days': 0,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> _createVersion3Schema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS practice_redemptions (
        redemption_id TEXT PRIMARY KEY NOT NULL,
        activity_date TEXT NOT NULL,
        leaves_spent INTEGER NOT NULL
          CHECK (leaves_spent > 0),
        questions_granted INTEGER NOT NULL
          CHECK (questions_granted > 0),
        balance_after INTEGER NOT NULL
          CHECK (balance_after >= 0),
        used_questions_after INTEGER NOT NULL
          CHECK (used_questions_after >= 0),
        bonus_questions_after INTEGER NOT NULL
          CHECK (bonus_questions_after >= 0)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_redemptions_date
      ON practice_redemptions(activity_date)
    ''');
  }

  Future<void> initialize() async {
    await database;
  }
}
