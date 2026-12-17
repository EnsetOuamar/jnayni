import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Single access point to the local SQLite database.
///
/// Money is stored as INTEGER minor units (centimes): 12.50 MAD -> 1250.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'sandouq.db';
  static const _dbVersion = 4;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: (db, oldV, newV) async {
        // v3: each day can be marked as paid.
        if (oldV < 3) {
          await db.execute('ALTER TABLE daily_entries ADD COLUMN paid_date TEXT');
        }
        // v4: fixed loading amount (تحميل) per worker per day.
        if (oldV < 4) {
          await db.execute(
              'ALTER TABLE daily_entries ADD COLUMN loading_cents INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE workers (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        phone      TEXT,
        photo_path TEXT,
        is_active  INTEGER NOT NULL DEFAULT 1,   -- 0 = deleted (archived)
        created_at TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE price_history (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        price_cents    INTEGER NOT NULL CHECK (price_cents >= 0),
        effective_date TEXT    NOT NULL UNIQUE
      )
    ''');

    // One row per worker per day. price_cents = snapshot of that day's price.
    // paid_date: NULL = not paid yet, otherwise the date it was marked paid.
    await db.execute('''
      CREATE TABLE daily_entries (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id   INTEGER NOT NULL REFERENCES workers(id),
        entry_date  TEXT    NOT NULL,
        boxes       INTEGER NOT NULL CHECK (boxes >= 0),
        price_cents INTEGER NOT NULL,
        paid_date   TEXT,
        loading_cents INTEGER NOT NULL DEFAULT 0,
        UNIQUE (worker_id, entry_date)
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_entries_date ON daily_entries(entry_date)');

    await db.insert('price_history',
        {'price_cents': 0, 'effective_date': '2000-01-01'});
  }
}
