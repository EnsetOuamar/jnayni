import '../../core/date_utils.dart';
import '../database/app_database.dart';
import '../models/daily_entry.dart';
import '../models/report_models.dart';
import 'price_repository.dart';

class EntryRepository {
  final AppDatabase _appDb;
  final PriceRepository _prices;

  EntryRepository([AppDatabase? db, PriceRepository? prices])
      : _appDb = db ?? AppDatabase.instance,
        _prices = prices ?? PriceRepository();

  DailyEntry _fromMap(Map<String, Object?> m) => DailyEntry(
        id: m['id'] as int,
        workerId: m['worker_id'] as int,
        date: fromDbDate(m['entry_date'] as String),
        boxes: m['boxes'] as int,
        priceCents: m['price_cents'] as int,
        loadingCents: (m['loading_cents'] as int?) ?? 0,
        paidDate: m['paid_date'] == null
            ? null
            : fromDbDate(m['paid_date'] as String),
      );

  Future<List<DailyEntry>> entriesForDate(DateTime date) async {
    final db = await _appDb.database;
    final rows = await db.query('daily_entries',
        where: 'entry_date = ?', whereArgs: [toDbDate(date)]);
    return rows.map(_fromMap).toList();
  }

  /// All days with at least one box for a worker, newest first.
  Future<List<DailyEntry>> entriesForWorker(int workerId) async {
    final db = await _appDb.database;
    final rows = await db.query('daily_entries',
        where: 'worker_id = ? AND (boxes > 0 OR loading_cents > 0)',
        whereArgs: [workerId],
        orderBy: 'entry_date DESC');
    return rows.map(_fromMap).toList();
  }

  /// Saves the whole day at once (boxes + loading amounts).
  /// Rows already marked as paid are never modified.
  Future<void> saveDay(
    DateTime date,
    Map<int, int> boxesByWorker,
    Map<int, int> loadingByWorker,
  ) async {
    final db = await _appDb.database;
    final d = toDbDate(date);
    final ids = {...boxesByWorker.keys, ...loadingByWorker.keys};
    await db.transaction((txn) async {
      final price = await _prices.priceForDate(date, executor: txn);
      for (final id in ids) {
        final boxes = boxesByWorker[id] ?? 0;
        final loading = loadingByWorker[id] ?? 0;
        final updated = await txn.update(
          'daily_entries',
          {'boxes': boxes, 'price_cents': price, 'loading_cents': loading},
          where: 'worker_id = ? AND entry_date = ? AND paid_date IS NULL',
          whereArgs: [id, d],
        );
        if (updated == 0) {
          final exists = await txn.query('daily_entries',
              columns: ['id'],
              where: 'worker_id = ? AND entry_date = ?',
              whereArgs: [id, d],
              limit: 1);
          if (exists.isEmpty) {
            await txn.insert('daily_entries', {
              'worker_id': id,
              'entry_date': d,
              'boxes': boxes,
              'price_cents': price,
              'loading_cents': loading,
            });
          }
          // else: the row is paid -> left untouched.
        }
      }
    });
  }

  /// Marks one day as paid / not paid.
  Future<void> setPaid(int entryId, bool paid) async {
    final db = await _appDb.database;
    await db.update(
      'daily_entries',
      <String, Object?>{
        'paid_date': paid ? toDbDate(DateTime.now()) : null,
      },
      where: 'id = ?',
      whereArgs: [entryId],
    );
  }

  /// Marks every unpaid day of a worker as paid.
  Future<void> payAllUnpaid(int workerId) async {
    final db = await _appDb.database;
    await db.update(
      'daily_entries',
      <String, Object?>{'paid_date': toDbDate(DateTime.now())},
      where: 'worker_id = ? AND paid_date IS NULL AND (boxes > 0 OR loading_cents > 0)',
      whereArgs: [workerId],
    );
  }

  /// Re-applies the effective price to that day's UNPAID rows
  /// (used when the price is changed on the same day).
  Future<void> repriceDate(DateTime date) async {
    final db = await _appDb.database;
    final price = await _prices.priceForDate(date);
    await db.update('daily_entries', {'price_cents': price},
        where: 'entry_date = ? AND paid_date IS NULL',
        whereArgs: [toDbDate(date)]);
  }

  /// Totals per worker between [from] and [to] (inclusive).
  Future<List<WorkerTotal>> totalsByWorker(DateTime from, DateTime to) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery('''
      SELECT w.id AS worker_id, w.name AS name,
             SUM(e.boxes) AS boxes,
             SUM(e.boxes * e.price_cents + e.loading_cents) AS earnings
      FROM daily_entries e
      JOIN workers w ON w.id = e.worker_id
      WHERE e.entry_date BETWEEN ? AND ?
      GROUP BY w.id
      ORDER BY w.name COLLATE NOCASE
    ''', [toDbDate(from), toDbDate(to)]);
    return rows
        .map((r) => WorkerTotal(
              workerId: r['worker_id'] as int,
              workerName: r['name'] as String,
              boxes: r['boxes'] as int,
              earningsCents: r['earnings'] as int,
            ))
        .toList();
  }

  /// Per-day totals between [from] and [to] (inclusive), newest first.
  Future<List<DayTotal>> totalsByDay(DateTime from, DateTime to) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery('''
      SELECT entry_date,
             SUM(boxes) AS boxes,
             SUM(boxes * price_cents + loading_cents) AS earnings
      FROM daily_entries
      WHERE entry_date BETWEEN ? AND ?
      GROUP BY entry_date
      ORDER BY entry_date DESC
    ''', [toDbDate(from), toDbDate(to)]);
    return rows
        .map((r) => DayTotal(
              date: fromDbDate(r['entry_date'] as String),
              boxes: r['boxes'] as int,
              earningsCents: r['earnings'] as int,
            ))
        .toList();
  }
}
