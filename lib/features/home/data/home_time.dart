import '../../prayer/data/prayer_schedule.dart';

/// Which adhkar belong to this part of the day.
enum AdhkarTime { morning, evening }

/// Morning adhkar from midnight until Dhuhr, evening adhkar from Dhuhr on
/// (their time begins at Asr; between Dhuhr and Asr they are what comes
/// next). Without prayer times (no location set), noon is the boundary.
AdhkarTime adhkarTimeAt(DateTime now, DayPrayerTimes? today) {
  final noon = today?.dhuhr ?? DateTime(now.year, now.month, now.day, 12);
  return now.isBefore(noon) ? AdhkarTime.morning : AdhkarTime.evening;
}

/// A short relative time for "played …" lines: "just now", "5 min ago",
/// "3 h ago", "yesterday", "4 days ago", or the date.
String formatAgo(DateTime then, DateTime now) {
  final d = now.difference(then);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'yesterday';
  if (d.inDays < 7) return '${d.inDays} days ago';
  return formatDay(then.toLocal());
}

const _weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
  'Sunday',
];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// "Tuesday, 1 December".
String formatDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
