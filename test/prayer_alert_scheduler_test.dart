import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:deen_audio/features/prayer/data/alert_plan.dart';
import 'package:deen_audio/features/prayer/data/alert_scheduler.dart';
import 'package:deen_audio/features/prayer/data/fired_alert_log.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_zone.dart';

const _cal = LondonCalendar();
final _today = DateTime.utc(2026, 12, 1);
DateTime _at(int h, [int m = 0, int s = 0]) =>
    LondonCalendar.at(_today, h, m).add(Duration(seconds: s));

/// Timers that run only when the test says so. Like Dart's real timers they
/// measure elapsed (monotonic) time, so a wall-clock jump does not fire them.
class _Timers {
  final pending = <({Duration wait, void Function() fn, _T timer})>[];

  Timer create(Duration wait, void Function() fn) {
    final t = _T();
    pending.add((wait: wait, fn: fn, timer: t));
    return t;
  }

  ({Duration wait, void Function() fn, _T timer}) get live =>
      pending.lastWhere((p) => p.timer.isActive);

  /// Runs the live timer's callback.
  void fire() => live.fn();
}

class _T implements Timer {
  bool _active = true;
  @override
  void cancel() => _active = false;
  @override
  bool get isActive => _active;
  @override
  int get tick => 0;
}

/// Storage for the fired log that survives "restarts".
class _Store {
  String? value;
  int writes = 0;
}

void main() {
  late DateTime now;
  late _Timers timers;
  late _Store store;
  late List<DueAlert> delivered;
  var settings = const PrayerAlertSettings().withMode(Prayer.asr, AlertMode.athan);

  FiredAlertLog log() => FiredAlertLog(
        read: () async => store.value,
        write: (v) async {
          store.value = v;
          store.writes++;
        },
      );

  AlertScheduler scheduler({
    DayPrayerTimes Function(DateTime)? times,
  }) =>
      AlertScheduler(
        clock: () => now,
        plan: (t) => planAlerts(
          now: t,
          timesFor: times ?? londonTimes,
          settings: settings,
          calendar: _cal,
        ),
        select: (plan, t, fired) => selectDue(
          plan: plan,
          now: t,
          fired: fired,
          settings: settings,
          calendar: _cal,
        ),
        deliver: (d) async => delivered.add(d),
        log: log(),
        timer: timers.create,
      );

  setUp(() {
    timers = _Timers();
    store = _Store();
    delivered = [];
    settings = const PrayerAlertSettings().withMode(Prayer.asr, AlertMode.athan);
  });

  test('fires at the prayer time, waking exactly then', () async {
    now = _at(15, 29, 40);
    final s = scheduler();
    await s.start();
    expect(delivered, isEmpty);
    expect(timers.live.wait, const Duration(seconds: 20));
    expect(s.nextAlert!.key, 'asr@2026-12-01');

    now = _at(15, 30);
    timers.fire();
    expect(delivered.single.alert.key, 'asr@2026-12-01');
    expect(delivered.single.mode, AlertMode.athan);
    s.dispose();
  });

  test('never waits longer than the max tick', () async {
    now = _at(13);
    final s = scheduler();
    await s.start();
    expect(timers.live.wait, AlertScheduler.defaultMaxTick);
    s.dispose();
    expect(timers.pending.every((p) => !p.timer.isActive), isTrue);
  });

  group('resume after sleep (wall clock jumps, timer does not)', () {
    test('woken 15 min after Asr: one silent, late notification', () async {
      now = _at(15);
      final s = scheduler();
      await s.start();
      now = _at(15, 45); // suspended; the short timer fires on resume
      timers.fire();
      expect(delivered.single.alert.prayer, Prayer.asr);
      expect(delivered.single.mode, AlertMode.silent);
      expect(delivered.single.late, isTrue);
      now = _at(15, 45, 30);
      timers.fire();
      expect(delivered, hasLength(1));
      s.dispose();
    });

    test('woken hours later: nothing stale is announced', () async {
      now = _at(15);
      final s = scheduler();
      await s.start();
      now = _at(19, 30); // Asr and Maghrib both long past
      timers.fire();
      expect(delivered, isEmpty);
      expect(s.nextAlert!.key, 'isha@2026-12-01');
      s.dispose();
    });
  });

  group('dedupe', () {
    test('a restart does not fire the same prayer again', () async {
      now = _at(15, 30, 5);
      final first = scheduler();
      await first.start();
      expect(delivered, hasLength(1));
      first.dispose();
      await pumpEventQueue(); // the log write lands before the "restart"

      now = _at(15, 31);
      final second = scheduler();
      await second.start();
      expect(delivered, hasLength(1));
      second.dispose();
    });

    test('the clock going back and forward again does not re-fire', () async {
      now = _at(15, 30, 5);
      final s = scheduler();
      await s.start();
      now = _at(15, 29, 50);
      timers.fire();
      now = _at(15, 30, 10);
      timers.fire();
      expect(delivered, hasLength(1));
      s.dispose();
    });

    test('a location change that moves the time does not re-fire', () async {
      now = _at(15, 30, 5);
      final s = scheduler();
      await s.start();
      s.dispose();
      await pumpEventQueue();
      // New coordinates put Asr two minutes later; same prayer, same date.
      DayPrayerTimes shifted(DateTime day) {
        final t = londonTimes(day);
        return DayPrayerTimes(
          fajr: t.fajr,
          sunrise: t.sunrise,
          dhuhr: t.dhuhr,
          asr: t.asr.add(const Duration(minutes: 2)),
          maghrib: t.maghrib,
          isha: t.isha,
        );
      }

      now = _at(15, 32, 30);
      final again = scheduler(times: shifted);
      await again.start();
      expect(delivered, hasLength(1));
      again.dispose();
    });
  });

  test('refresh picks up changed settings at once', () async {
    now = _at(12, 30, 30);
    settings = const PrayerAlertSettings().withMode(Prayer.dhuhr, AlertMode.off);
    final s = scheduler();
    await s.start();
    expect(delivered, isEmpty);
    settings = settings.withMode(Prayer.dhuhr, AlertMode.chime);
    s.refresh();
    expect(delivered.single.mode, AlertMode.chime);
    s.dispose();
  });

  test('the log keeps only recent keys', () async {
    final l = log();
    await l.load();
    for (var i = 0; i < FiredAlertLog.capacity + 5; i++) {
      l.add('k$i');
    }
    await pumpEventQueue();
    final reloaded = log();
    await reloaded.load();
    expect(reloaded.keys, hasLength(FiredAlertLog.capacity));
    expect(reloaded.keys, contains('k${FiredAlertLog.capacity + 4}'));
    expect(reloaded.keys, isNot(contains('k0')));
  });

  test('a damaged log is treated as empty', () async {
    store.value = '{not json';
    final l = log();
    await l.load();
    expect(l.keys, isEmpty);
  });
}
