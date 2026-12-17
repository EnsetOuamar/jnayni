/// Converts Arabic-Indic digits (٠-٩) and the Arabic decimal separator
/// to Western ones so numbers typed on an Arabic keyboard still parse.
String normalizeDigits(String input) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in input.split('')) {
    final i = arabic.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (ch == '٫' || ch == ',') {
      b.write('.');
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

/// 1250 -> "12.50 د.م."   |   1200 -> "12 د.م."
String formatMad(int cents) {
  final v = cents / 100;
  final s = cents % 100 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  return '$s د.م.';
}

/// Number only, for text fields: 1250 -> "12.5"
String madToField(int cents) {
  final v = cents / 100;
  return cents % 100 == 0 ? v.toStringAsFixed(0) : v.toString();
}

/// "12.5" -> 1250. Returns null if invalid or negative.
int? parseMadToCents(String input) {
  final v = double.tryParse(normalizeDigits(input.trim()));
  if (v == null || v < 0) return null;
  return (v * 100).round();
}
