import 'package:sqflite/sqflite.dart';
import '../../core/date_utils.dart';
import '../database/app_database.dart';

class PriceRepository {
  final AppDatabase _appDb;
  PriceRepository([AppDatabase? db]) : _appDb = db ?? AppDatabase.instance;

  /// Price per box that applies on [date].
  Future<int> priceForDate(DateTime date, {DatabaseExecutor? executor}) async {
    final db = executor ?? await _appDb.database;
    final rows = await db.query(
      'price_history',
      columns: ['price_cents'],
      where: 'effective_date <= ?',
      whereArgs: [toDbDate(date)],
      orderBy: 'effective_date DESC',
      limit: 1,
    );
    return rows.first['price_cents'] as int;
  }

  Future<int> currentPrice() => priceForDate(DateTime.now());

  /// Sets the price from [from] onwards (default: today).
  /// Past days keep their old price. If a price was already set for the
  /// same date it is replaced.
  Future<void> setPrice(int priceCents, {DateTime? from}) async {
    final db = await _appDb.database;
    await db.insert(
      'price_history',
      {
        'price_cents': priceCents,
        'effective_date': toDbDate(from ?? DateTime.now()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
