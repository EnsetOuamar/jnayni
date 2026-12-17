import '../database/app_database.dart';
import '../models/worker.dart';

class WorkerRepository {
  final AppDatabase _appDb;
  WorkerRepository([AppDatabase? db]) : _appDb = db ?? AppDatabase.instance;

  Future<List<Worker>> getAll() async {
    final db = await _appDb.database;
    final rows = await db.query('workers',
        where: 'is_active = 1', orderBy: 'name COLLATE NOCASE');
    return rows.map(Worker.fromMap).toList();
  }

  Future<int> add(Worker w) async {
    final db = await _appDb.database;
    return db.insert('workers', w.toMap()..remove('id'));
  }

  Future<void> update(Worker w) async {
    final db = await _appDb.database;
    await db.update('workers', w.toMap(), where: 'id = ?', whereArgs: [w.id]);
  }

  /// "Delete" = archive. The worker disappears from lists but past entries
  /// and reports stay correct.
  Future<void> delete(int id) async {
    final db = await _appDb.database;
    await db.update('workers', {'is_active': 0},
        where: 'id = ?', whereArgs: [id]);
  }
}
