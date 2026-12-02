import 'package:adhan/adhan.dart';
import 'package:deen_audio/features/prayer/data/alert_plan.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_zone.dart';

const _cal = LondonCalendar();
final _today = DateTime.utc(2026, 12, 1);
DateTime _at(int h, [int m = 0, int s = 0]) =>
    LondonCalendar.at(_today, h, m).add(Duration(seconds: s));

List<DueAlert> _due(
  DateTime now, {
  PrayerAlertSettings settings = const PrayerAlertSettings(),
  Set<String> fired = const {},
}) =>
    selectDue(
      plan: planAlerts(
          now: now, timesFor: londonTimes, settings: settings, calendar: _cal),
      now: now,
      fired: fired,
      settings: settings,
      calendar: _cal,
    );

final _asrAthan = const PrayerAlertSettings().withMode(Prayer.asr, AlertMode.athan);

void main() {
  test('nothing is due before the time', () {
    expect(_due(_at(15, 29, 59), settings: _asrAthan), isEmpty);
  });

  test('on time: the chosen mode', () {
    final due = _due(_at(15, 30, 20), settings: _asrAthan);
    expect(due.single.alert.key, 'asr@2026-12-01');
    expect(due.single.mode, AlertMode.athan);
    expect(due.single.late, isFalse);
  });

  test('late (after sleep): a silent notification, no athan', () {
    final due = _due(_at(15, 50), settings: _asrAthan);
    expect(due.single.mode, AlertMode.silent);
    expect(due.single.late, isTrue);
  });

  test('missed by more than 30 min: skipped', () {
    expect(_due(_at(16, 5), settings: _asrAthan), isEmpty);
  });

  test('an alert already fired is never due again', () {
    expect(_due(_at(15, 31), settings: _asrAthan, fired: {'asr@2026-12-01'}),
        isEmpty);
  });

  group('reminders', () {
    final withReminder = _asrAthan.copyWith(reminderMinutes: 10);

    test('fire as a silent notification before the prayer', () {
      final due = _due(_at(15, 20, 5), settings: withReminder);
      expect(due.single.alert.kind, AlertKind.reminder);
      expect(due.single.mode, AlertMode.silent);
    });

    test('are dropped once the prayer time has come', () {
      final due = _due(_at(15, 30, 10), settings: withReminder);
      final reminder =
          due.firstWhere((d) => d.alert.kind == AlertKind.reminder);
      expect(reminder.show, isFalse);
      final prayer = due.firstWhere((d) => d.alert.kind == AlertKind.prayer);
      expect(prayer.mode, AlertMode.athan);
    });

    test('are suppressed in quiet hours', () {
      final s = withReminder.copyWith(
          quietHours: const QuietHours(
              enabled: true, startMinute: 15 * 60, endMinute: 16 * 60));
      expect(_due(_at(15, 20, 5), settings: s).single.show, isFalse);
    });
  });

  group('quiet hours', () {
    QuietHours window(int startH, int endH) => QuietHours(
        enabled: true, startMinute: startH * 60, endMinute: endH * 60);

    test('turn a sounding alert into a silent notification', () {
      final s = _asrAthan.copyWith(quietHours: window(15, 16));
      expect(_due(_at(15, 30, 1), settings: s).single.mode, AlertMode.silent);
    });

    test('outside the window the sound stays', () {
      final s = _asrAthan.copyWith(quietHours: window(22, 5));
      expect(_due(_at(15, 30, 1), settings: s).single.mode, AlertMode.athan);
    });
  });

  test('when several are due at once only the latest keeps its sound', () {
    final s = const PrayerAlertSettings()
        .withMode(Prayer.maghrib, AlertMode.chime)
        .withMode(Prayer.isha, AlertMode.athan);
    // Maghrib 18:30 and Isha 20:00; pretend both are within the window by
    // asking at Isha with Maghrib unfired and a clock that jumped.
    final now = _at(20, 0, 30);
    final due = selectDue(
      plan: [
        for (final a in planAlerts(
            now: now, timesFor: londonTimes, settings: s, calendar: _cal))
          if (a.prayer == Prayer.maghrib && a.key.contains('12-01'))
            a.copyWith(at: _at(19, 59))
          else
            a,
      ],
      now: now,
      fired: const {},
      settings: s,
      calendar: _cal,
    );
    final shown = due.where((d) => d.show).toList();
    expect(shown.map((d) => d.alert.prayer), [Prayer.maghrib, Prayer.isha]);
    expect(shown.first.mode, AlertMode.silent);
    expect(shown.last.mode, AlertMode.athan);
  });

  test('every mode passes through on time', () {
    for (final mode in [AlertMode.silent, AlertMode.chime, AlertMode.athan]) {
      final s = const PrayerAlertSettings().withMode(Prayer.dhuhr, mode);
      expect(_due(_at(12, 30, 1), settings: s).single.mode, mode,
          reason: mode.name);
    }
  });

  test('sunrise is announced only when turned on', () {
    expect(_due(_at(6, 30, 1)), isEmpty);
    final s =
        const PrayerAlertSettings().withMode(Prayer.sunrise, AlertMode.chime);
    expect(_due(_at(6, 30, 1), settings: s).single.alert.prayer,
        Prayer.sunrise);
  });
}
