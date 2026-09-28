const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Today", "Yesterday", or a short date such as "Sep 25" ("Dec 31, 2025"
/// in another year), by the local calendar.
String relativeDay(DateTime when, DateTime now) {
  final day = _calendarDay(when.toLocal());
  final today = _calendarDay(now.toLocal());
  final days = today.difference(day).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  final short = '${_months[day.month - 1]} ${day.day}';
  return day.year == today.year ? short : '$short, ${day.year}';
}

/// Midnight UTC on [local]'s calendar date, so daylight-saving changes
/// can't make two dates 23 hours apart.
DateTime _calendarDay(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);
