/// Display text for the reading progress view. Pure functions, no widgets.
library;

/// "0 min", "under 1 min", "12 min", "1 h", "2 h 15 min".
String formatReadingTime(Duration d) {
  if (d <= Duration.zero) return '0 min';
  if (d < const Duration(minutes: 1)) return 'under 1 min';
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// 6236 → "6,236".
String formatCount(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 0 → "0%", 0.004 → "0.4%", 0.193 → "19%", never "100%" until complete.
String formatPercent(double fraction) {
  final p = fraction * 100;
  if (p <= 0) return '0%';
  if (p < 1) return '${p.toStringAsFixed(1)}%';
  if (p >= 100) return '100%';
  return '${p.floor()}%';
}

const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Single-letter weekday for a calendar day (DateTime.weekday, 1 = Monday).
String weekdayInitial(DateTime day) => _weekdayInitials[day.weekday - 1];

/// Full weekday name, for tooltips and screen readers.
String weekdayName(DateTime day) => _weekdayNames[day.weekday - 1];
