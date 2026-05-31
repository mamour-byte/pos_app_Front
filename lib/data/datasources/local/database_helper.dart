import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const _dbName = 'pos_offline.db';
  static const _dbVersion = 1;

  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE offline_sales (
        id          TEXT PRIMARY KEY,
        offlineId   TEXT NOT NULL UNIQUE,
        payload     TEXT NOT NULL,
        status      TEXT NOT NULL DEFAULT 'pending',
        createdAt   INTEGER NOT NULL,
        retryCount  INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }
}
