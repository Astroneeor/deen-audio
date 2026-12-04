import 'package:adhan/adhan.dart' show Prayer;

/// Display name of a prayer time.
String prayerName(Prayer p) => switch (p) {
  Prayer.fajr => 'Fajr',
  Prayer.sunrise => 'Sunrise',
  Prayer.dhuhr => 'Dhuhr',
  Prayer.asr => 'Asr',
  Prayer.maghrib => 'Maghrib',
  Prayer.isha => 'Isha',
  Prayer.none => '',
};

/// 12-hour local clock time, e.g. "3:07 PM".
String formatClock(DateTime t) {
  final l = t.toLocal();
  final h = l.hour == 0 ? 12 : (l.hour > 12 ? l.hour - 12 : l.hour);
  final m = l.minute.toString().padLeft(2, '0');
  return '$h:$m ${l.hour < 12 ? 'AM' : 'PM'}';
}

/// "in 2 h 05 min", "in 12 min", "in 40 s", "now".
String formatCountdown(Duration d) {
  if (d <= Duration.zero) return 'now';
  if (d < const Duration(minutes: 1)) return 'in ${d.inSeconds} s';
  // Round up so "in 1 min" lasts until the minute is over.
  final minutes = (d.inSeconds + 59) ~/ 60;
  if (minutes < 60) return 'in $minutes min';
  final h = minutes ~/ 60;
  final m = (minutes % 60).toString().padLeft(2, '0');
  return 'in $h h $m min';
}

/// Minutes after midnight as a 24-hour time, e.g. 1320 → "22:00".
String formatMinuteOfDay(int minute) {
  final h = (minute ~/ 60).toString().padLeft(2, '0');
  final m = (minute % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// The honest caveat shown wherever prayer times are: they are calculated,
/// by the named method, and the local mosque has the last word.
String calculatedTimesNote(String methodName) =>
    'Times are calculated with the $methodName method and can differ by a '
    'few minutes from your local mosque. Follow your mosque.';
