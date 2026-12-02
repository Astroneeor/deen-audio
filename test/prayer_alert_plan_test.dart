import 'package:adhan/adhan.dart';
import 'package:deen_audio/features/prayer/data/alert_plan.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_zone.dart';

const _cal = LondonCalendar();
DateTime _day(int m, int d) => DateTime.utc(2026, m, d);

List<PlannedAlert> _plan(
  DateTime now, {
  PrayerAlertSettings settings = const PrayerAlertSettings(),
  bool ishaAfterMidnight = false,
}) =>
    planAlerts(
      now: now,
      timesFor: (day) => londonTimes(day, ishaAfterMidnight: ishaAfterMidnight),
      settings: settings,
      calendar: _cal,
    );

void main() {
  group('planAlerts', () {
    test('plans yesterday, today and tomorrow, sorted, sunrise left out', () {
      final plan = _plan(LondonCalendar.at(_day(12, 1), 13));
      expect(plan.map((a) => a.at), orderedEquals([...plan.map((a) => a.at)]
        ..sort()));
      expect(plan.where((a) => a.prayer == Prayer.sunrise), isEmpty);
      expect(plan.length, 15); // 5 prayers × 3 days
      expect(plan.first.key, 'fajr@2026-11-30');
      expect(plan.last.key, 'isha@2026-12-02');
    });

    test('off prayers are not planned, reminders get their own key', () {
      final settings = const PrayerAlertSettings()
          .withMode(Prayer.asr, AlertMode.off)
          .copyWith(reminderMinutes: 10);
      final plan = _plan(LondonCalendar.at(_day(12, 1), 13), settings: settings);
      expect(plan.where((a) => a.prayer == Prayer.asr), isEmpty);
      final dhuhr = plan.where((a) => a.key.startsWith('dhuhr@2026-12-01'));
      expect(dhuhr.map((a) => a.key),
          ['dhuhr@2026-12-01/reminder', 'dhuhr@2026-12-01']);
      final reminder = dhuhr.first;
      expect(reminder.kind, AlertKind.reminder);
      expect(reminder.prayerTime.difference(reminder.at),
          const Duration(minutes: 10));
    });

    test('a day adhan cannot calculate is skipped, not fatal', () {
      final plan = planAlerts(
        now: LondonCalendar.at(_day(12, 1), 13),
        timesFor: (day) => day == _day(12, 1)
            ? throw ArgumentError('polar')
            : londonTimes(day),
        settings: const PrayerAlertSettings(),
        calendar: _cal,
      );
      expect(plan.length, 10);
      expect(plan.any((a) => a.key.contains('2026-12-01')), isFalse);
    });
  });

  group('across midnight', () {
    test("Isha after midnight keeps the previous date's key", () {
      final now = LondonCalendar.at(_day(6, 21), 0, 41);
      final due = selectDue(
        plan: _plan(now, ishaAfterMidnight: true),
        now: now,
        fired: const {},
        settings: const PrayerAlertSettings(),
        calendar: _cal,
      );
      expect(due.map((d) => d.alert.key), ['isha@2026-06-20']);
      expect(due.single.mode, AlertMode.silent);
    });

    test("after Isha the next alert is tomorrow's Fajr", () {
      final now = LondonCalendar.at(_day(12, 1), 21);
      final next = nextAlertAfter(_plan(now), now)!;
      expect(next.key, 'fajr@2026-12-02');
    });
  });

  group('DST (Europe/London rules)', () {
    test('spring forward: Fajr follows the wall clock, 04:00 UTC', () {
      final now = LondonCalendar.at(_day(3, 28), 23);
      final fajr =
          _plan(now).firstWhere((a) => a.key == 'fajr@2026-03-29');
      expect(fajr.at, DateTime.utc(2026, 3, 29, 4));
      final dayBefore =
          _plan(now).firstWhere((a) => a.key == 'fajr@2026-03-28');
      expect(dayBefore.at, DateTime.utc(2026, 3, 28, 5));
    });

    test('fall back: every key once, instants strictly increasing', () {
      final now = LondonCalendar.at(_day(10, 25), 3);
      final plan = _plan(now, settings: const PrayerAlertSettings()
          .copyWith(reminderMinutes: 5));
      final keys = plan.map((a) => a.key).toList();
      expect(keys.toSet().length, keys.length);
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isAfter(plan[i - 1].at), isTrue, reason: keys[i]);
      }
      expect(plan.firstWhere((a) => a.key == 'fajr@2026-10-25').at,
          DateTime.utc(2026, 10, 25, 5));
      expect(plan.firstWhere((a) => a.key == 'fajr@2026-10-24').at,
          DateTime.utc(2026, 10, 24, 4));
    });

    test('quiet hours use local time on both sides of the change', () {
      final settings = const PrayerAlertSettings()
          .withMode(Prayer.fajr, AlertMode.athan)
          .copyWith(
            quietHours: const QuietHours(
                enabled: true, startMinute: 22 * 60, endMinute: 5 * 60 + 30),
          );
      for (final day in [_day(3, 28), _day(3, 29)]) {
        final now = LondonCalendar.at(day, 5);
        final due = selectDue(
          plan: _plan(now, settings: settings),
          now: now,
          fired: const {},
          settings: settings,
          calendar: _cal,
        );
        expect(due.single.alert.prayer, Prayer.fajr, reason: '$day');
        expect(due.single.mode, AlertMode.silent, reason: '$day');
      }
    });
  });
}
