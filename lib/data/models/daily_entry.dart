class DailyEntry {
  final int? id;
  final int workerId;
  final DateTime date;
  final int boxes;

  /// Price per box that applied on [date] (snapshot).
  final int priceCents;

  /// Fixed loading (تحميل) amount earned this day. 0 = did not load.
  final int loadingCents;

  /// null = not paid yet.
  final DateTime? paidDate;

  const DailyEntry({
    this.id,
    required this.workerId,
    required this.date,
    required this.boxes,
    required this.priceCents,
    this.loadingCents = 0,
    this.paidDate,
  });

  bool get isPaid => paidDate != null;
  int get boxesEarningsCents => boxes * priceCents;

  /// Boxes + loading.
  int get earningsCents => boxesEarningsCents + loadingCents;
}
