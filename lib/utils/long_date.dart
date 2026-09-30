const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "30 September 2026", by the local calendar. The app has no intl
/// package, and a certificate wants the whole month name.
String longDate(DateTime when) {
  final local = when.toLocal();
  return '${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}
