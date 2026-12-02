import 'package:deen_audio/features/prayer/data/alert_plan.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';

/// A time zone with Europe/London's 2026 rules (GMT, and BST = UTC+1 from
/// 29 March 01:00 UTC to 25 October 01:00 UTC), independent of the machine's
/// own zone, so DST cases are deterministic.
class LondonCalendar extends AlertCalendar {
  const LondonCalendar();

  static final bstStart = DateTime.utc(2026, 3, 29, 1);
  static final bstEnd = DateTime.utc(2026, 10, 25, 1);

  static Duration offsetAt(DateTime instant) {
    final u = instant.toUtc();
    return !u.isBefore(bstStart) && u.isBefore(bstEnd)
        ? const Duration(hours: 1)
        : Duration.zero;
  }

  /// The local wall-clock reading of [instant], as a UTC DateTime.
  static DateTime wall(DateTime instant) =>
      instant.toUtc().add(offsetAt(instant));

  /// The instant at wall-clock time [h]:[m] on the local date [day].
  /// (Times inside the skipped spring hour are not used by the tests.)
  static DateTime at(DateTime day, int h, [int m = 0]) {
    final asUtc = DateTime.utc(day.year, day.month, day.day, h, m);
    final summer = asUtc.subtract(const Duration(hours: 1));
    return offsetAt(summer) == const Duration(hours: 1) ? summer : asUtc;
  }

  @override
  DateTime dayOf(DateTime instant) {
    final w = wall(instant);
    return DateTime.utc(w.year, w.month, w.day);
  }

  @override
  int minuteOfDay(DateTime instant) {
    final w = wall(instant);
    return w.hour * 60 + w.minute;
  }
}

/// Fixed wall-clock prayer times in [LondonCalendar]: Fajr 05:00, sunrise
/// 06:30, Dhuhr 12:30, Asr 15:30, Maghrib 18:30, Isha 20:00 — unless
/// [ishaAfterMidnight], when Isha is 00:40 on the following date (as at
/// high latitudes in summer).
DayPrayerTimes londonTimes(DateTime day, {bool ishaAfterMidnight = false}) {
  DateTime t(int h, [int m = 0]) => LondonCalendar.at(day, h, m);
  return DayPrayerTimes(
    fajr: t(5),
    sunrise: t(6, 30),
    dhuhr: t(12, 30),
    asr: t(15, 30),
    maghrib: t(18, 30),
    isha: ishaAfterMidnight
        ? LondonCalendar.at(
            DateTime.utc(day.year, day.month, day.day + 1), 0, 40)
        : t(20),
  );
}
