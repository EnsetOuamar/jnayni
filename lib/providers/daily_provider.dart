import 'package:flutter/foundation.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/price_repository.dart';

/// State of the "daily entry" screen: selected day, that day's price,
/// the box count for each worker, and whether the day is locked.
class DailyProvider extends ChangeNotifier {
  DailyProvider({EntryRepository? entries, PriceRepository? prices})
      : _entries = entries ?? EntryRepository(),
        _prices = prices ?? PriceRepository();

  final EntryRepository _entries;
  final PriceRepository _prices;

  DateTime _date = _today();
  int _priceCents = 0;
  final Map<int, int> _boxes = {}; // workerId -> boxes
  final Map<int, int> _loadingByWorker = {}; // workerId -> loading amount (cents)
  Set<int> _paid = {}; // workers already paid for this day
  bool _dirty = false;
  bool _loading = true;
  bool _locked = false;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get date => _date;
  int get priceCents => _priceCents;
  bool get dirty => _dirty;
  bool get loading => _loading;
  bool get isToday => _date == _today();

  /// A saved day is locked: +/- do nothing until the user unlocks it.
  bool get locked => _locked;

  bool isPaid(int workerId) => _paid.contains(workerId);
  int boxesOf(int workerId) => _boxes[workerId] ?? 0;
  int loadingOf(int workerId) => _loadingByWorker[workerId] ?? 0;
  int get totalLoadingCents =>
      _loadingByWorker.values.fold(0, (a, b) => a + b);
  int get totalBoxes => _boxes.values.fold(0, (a, b) => a + b);
  int get totalEarningsCents => totalBoxes * _priceCents + totalLoadingCents;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _priceCents = await _prices.priceForDate(_date);
    final rows = await _entries.entriesForDate(_date);
    _boxes
      ..clear()
      ..addEntries(rows.map((e) => MapEntry(e.workerId, e.boxes)));
    _paid = rows.where((e) => e.isPaid).map((e) => e.workerId).toSet();
    _loadingByWorker
      ..clear()
      ..addEntries(rows.map((e) => MapEntry(e.workerId, e.loadingCents)));
    _locked = rows.isNotEmpty;
    _dirty = false;
    _loading = false;
    notifyListeners();
  }

  /// Re-reads only the paid status (after returning from worker details).
  Future<void> refreshPaid() async {
    final rows = await _entries.entriesForDate(_date);
    _paid = rows.where((e) => e.isPaid).map((e) => e.workerId).toSet();
    notifyListeners();
  }

  void setBoxes(int workerId, int value) {
    if (_locked || _paid.contains(workerId)) return;
    _boxes[workerId] = value < 0 ? 0 : value;
    _dirty = true;
    notifyListeners();
  }

  /// Sets the loading (تحميل) crew for the day: every worker in [ids]
  /// gets [cents]; everyone else gets 0. Paid workers are left untouched.
  void applyLoading(Set<int> ids, int cents) {
    if (_locked) return;
    for (final id in {..._loadingByWorker.keys, ...ids}) {
      if (_paid.contains(id)) continue;
      _loadingByWorker[id] = ids.contains(id) ? cents : 0;
    }
    _dirty = true;
    notifyListeners();
  }

  void unlock() {
    _locked = false;
    notifyListeners();
  }

  Future<void> save() async {
    await _entries.saveDay(_date, Map.of(_boxes), Map.of(_loadingByWorker));
    _dirty = false;
    _locked = true;
    await refreshPaid();
  }

  /// Moves to another day. Unsaved numbers are saved first.
  Future<void> changeDate(DateTime d) async {
    final target = DateTime(d.year, d.month, d.day);
    if (target.isAfter(_today())) return;
    if (_dirty) await save();
    _date = target;
    await load();
  }

  /// New price applies from today onwards; past days are untouched.
  Future<void> setPrice(int cents) async {
    await _prices.setPrice(cents);
    await _entries.repriceDate(_today());
    _priceCents = await _prices.priceForDate(_date);
    notifyListeners();
  }
}
