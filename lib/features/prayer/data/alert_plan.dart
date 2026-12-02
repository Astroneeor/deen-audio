import 'package:adhan/adhan.dart' show Prayer;

import 'prayer_alert_settings.dart';
import 'prayer_schedule.dart';

/// Maps instants to the user's local calendar. Production uses this
/// computer's time zone; tests substitute a zone with fixed DST rules.
class AlertCalendar {
  const AlertCalendar();

  /// The local calendar date of [instant], as a UTC-midnight label.
  DateTime dayOf(DateTime instant) {
    final l = instant.toLocal();
    return DateTime.utc(l.year, l.month, l.day);
  }

  /// Minutes after local midnight at [instant] (for quiet hours).
  int minuteOfDay(DateTime instant) {
    final l = instant.toLocal();
    return l.hour * 60 + l.minute;
  }
}

enum AlertKind { prayer, reminder }

/// One notification the scheduler intends to show.
class PlannedAlert {
  final Prayer prayer;
  final AlertKind kind;

  /// When to fire: the prayer time, or the reminder time before it.
  final DateTime at;
  final DateTime prayerTime;

  /// The mode chosen for [prayer].
  final AlertMode mode;

  /// Identifies this alert across restarts and recalculations: the prayer and
  /// the date it belongs to (not its exact time, which moves when the
  /// location or method changes), e.g. `isha@2026-06-20` or
  /// `asr@2026-12-01/reminder`.
  final String key;

  const PlannedAlert({
    required this.prayer,
    required this.kind,
    required this.at,
    required this.prayerTime,
    required this.mode,
    required this.key,
  });

  PlannedAlert copyWith({DateTime? at}) => PlannedAlert(
        prayer: prayer,
        kind: kind,
        at: at ?? this.at,
        prayerTime: prayerTime,
        mode: mode,
        key: key,
      );

  @override
  String toString() => 'PlannedAlert($key at $at, ${mode.id})';
}

String alertKey(Prayer prayer, DateTime day, AlertKind kind) {
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${day.year}-${two(day.month)}-${two(day.day)}';
  return '${prayer.name}@$date${kind == AlertKind.reminder ? '/reminder' : ''}';
}

/// Every alert for the local days before, of and after [now], sorted by time.
/// Yesterday is included because its Isha can fall after midnight.
/// [timesFor] gets a UTC-midnight date label; days it cannot calculate
/// (it throws [ArgumentError], e.g. polar regions) are skipped.
List<PlannedAlert> planAlerts({
  required DateTime now,
  required DayPrayerTimes Function(DateTime day) timesFor,
  required PrayerAlertSettings settings,
  AlertCalendar calendar = const AlertCalendar(),
}) {
  final today = calendar.dayOf(now);
  final reminder = Duration(minutes: settings.reminderMinutes);
  final alerts = <PlannedAlert>[];
  for (final offset in const [-1, 0, 1]) {
    final day = DateTime.utc(today.year, today.month, today.day + offset);
    final DayPrayerTimes times;
    try {
      times = timesFor(day);
    } on ArgumentError {
      continue;
    }
    for (final prayer in PrayerAlertSettings.alertPrayers) {
      final mode = settings.modeOf(prayer);
      if (mode == AlertMode.off) continue;
      final time = times.timeOf(prayer);
      PlannedAlert make(AlertKind kind, DateTime at) => PlannedAlert(
            prayer: prayer,
            kind: kind,
            at: at,
            prayerTime: time,
            mode: mode,
            key: alertKey(prayer, day, kind),
          );
      if (reminder > Duration.zero) {
        alerts.add(make(AlertKind.reminder, time.subtract(reminder)));
      }
      alerts.add(make(AlertKind.prayer, time));
    }
  }
  return alerts..sort((a, b) => a.at.compareTo(b.at));
}

/// The first alert strictly after [now], or null.
PlannedAlert? nextAlertAfter(List<PlannedAlert> plan, DateTime now) {
  for (final a in plan) {
    if (a.at.isAfter(now)) return a;
  }
  return null;
}

/// An alert whose time has come, with how it should actually be delivered.
class DueAlert {
  final PlannedAlert alert;

  /// [AlertMode.off] means: record it as fired, show nothing.
  final AlertMode mode;

  /// Fired after [onTimeWindow] (e.g. the computer was asleep).
  final bool late;

  const DueAlert(this.alert, this.mode, {this.late = false});

  bool get show => mode != AlertMode.off;
}

/// Up to this late an alert is delivered as chosen.
const onTimeWindow = Duration(minutes: 2);

/// Up to this late a prayer is still announced, silently; after that it is
/// skipped (an athan hours late, after waking the computer, would be wrong).
const missedWindow = Duration(minutes: 30);

/// The alerts from [plan] that are due at [now] and not yet in [fired].
///
/// - Prayer alerts: on time → the chosen mode; late → silent; more than
///   [missedWindow] late → not returned at all.
/// - Reminders: silent; dropped once the prayer time has come.
/// - Quiet hours (local time of the alert): no sound, no reminders.
/// - If several are due at once only the latest may make a sound.
List<DueAlert> selectDue({
  required List<PlannedAlert> plan,
  required DateTime now,
  required Set<String> fired,
  required PrayerAlertSettings settings,
  AlertCalendar calendar = const AlertCalendar(),
}) {
  final due = <DueAlert>[];
  for (final a in plan) {
    if (a.at.isAfter(now) || fired.contains(a.key)) continue;
    final lateness = now.difference(a.at);
    if (lateness > missedWindow) continue; // stale: never announced
    final quiet = settings.quietHours.contains(calendar.minuteOfDay(a.at));
    if (a.kind == AlertKind.reminder) {
      final moot = !now.isBefore(a.prayerTime) || quiet;
      due.add(DueAlert(a, moot ? AlertMode.off : AlertMode.silent,
          late: lateness > onTimeWindow));
      continue;
    }
    if (lateness > onTimeWindow || quiet) {
      due.add(DueAlert(a, AlertMode.silent, late: lateness > onTimeWindow));
    } else {
      due.add(DueAlert(a, a.mode));
    }
  }
  final lastSounding = due.lastIndexWhere((d) => d.mode.hasSound);
  return [
    for (var i = 0; i < due.length; i++)
      due[i].mode.hasSound && i != lastSounding
          ? DueAlert(due[i].alert, AlertMode.silent, late: due[i].late)
          : due[i],
  ];
}
