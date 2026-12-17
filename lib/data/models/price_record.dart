class PriceRecord {
  final int? id;
  final int priceCents;
  final DateTime effectiveDate;

  const PriceRecord({
    this.id,
    required this.priceCents,
    required this.effectiveDate,
  });

  double get price => priceCents / 100;
}
