/// Arabic day and month names with Western (0-9) digits.
///
/// To use other month names (e.g. يونيو / يوليو / أغسطس / سبتمبر ...),
/// just edit the lists below.
const _weekdays = [
  'الاثنين', // Monday
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد', // Sunday
];

const _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'ماي',
  'يونيو',
  'يوليوز',
  'غشت',
  'شتنبر',
  'أكتوبر',
  'نونبر',
  'دجنبر',
];

/// 2026-12-17 -> "الخميس 17 دجنبر 2026"
String formatArabicDate(DateTime d, {bool withWeekday = true}) {
  final date = '${d.day} ${_months[d.month - 1]} ${d.year}';
  return withWeekday ? '${_weekdays[d.weekday - 1]} $date' : date;
}
