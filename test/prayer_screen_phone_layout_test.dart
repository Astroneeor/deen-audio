// The prayer screen on a phone, for every "next prayer" case, at the three
// phone widths. The clock and the schedule are injected and the times are
// built as local wall-clock times, so the strings on screen ("10:40 PM",
// "Next · tomorrow") are the same in every time zone: the widest a row gets.
import 'package:adhan/adhan.dart' show Prayer;
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/prayer/data/athan_controller.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';
import 'package:deen_audio/features/prayer/providers/athan_providers.dart';
import 'package:deen_audio/features/prayer/providers/athan_settings_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/prayer/ui/prayer_screen.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';

class _Loc extends LocationNotifier {
  _Loc() : super(EmptySettingsRepository()) {
    state = const LocationSettings(
      latitude: 51.0447,
      longitude: -114.0719,
      calculationMethod: 'northAmerica',
      placeName: 'Calgary, Canada',
      methodChosen: true,
    );
  }
}

class _Alerts extends PrayerAlertSettingsNotifier {
  _Alerts(PrayerAlertSettings s) : super(EmptySettingsRepository()) {
    state = s;
  }
}

class _Controller implements AthanController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A day whose every time has a two-digit hour: the longest clock strings.
final _day = DateTime(2026, 6, 20);
DateTime _at(int h, int m, {int day = 20}) => DateTime(2026, 6, day, h, m);
final _today = DayPrayerTimes(
  fajr: _at(10, 2),
  sunrise: _at(10, 58),
  dhuhr: _at(11, 30),
  asr: _at(12, 15),
  maghrib: _at(22, 40),
  isha: _at(23, 55),
);

const _order = [
  Prayer.fajr,
  Prayer.dhuhr,
  Prayer.asr,
  Prayer.maghrib,
  Prayer.isha,
];

/// [next] is the upcoming prayer; with [tomorrow] it is tomorrow's Fajr.
({PrayerSchedule schedule, DateTime now}) _case(
  Prayer next, {
  bool tomorrow = false,
}) {
  final nextTime = tomorrow ? _at(10, 3, day: 21) : _today.timeOf(next);
  final i = _order.indexOf(next);
  return (
    schedule: PrayerSchedule(
      date: _day,
      today: _today,
      current: tomorrow || i == 0 ? Prayer.isha : _order[i - 1],
      next: next,
      nextTime: nextTime,
      validUntil: nextTime,
    ),
    // Far enough ahead for the longest countdown, "in 10 h 05 min".
    now: nextTime.subtract(const Duration(hours: 10, minutes: 5)),
  );
}

Future<void> _pump(
  WidgetTester tester,
  double width,
  Prayer next, {
  bool tomorrow = false,
  AlertMode mode = AlertMode.chime,
  bool athanPlaying = false,
}) async {
  tester.view.physicalSize = Size(width, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = _case(next, tomorrow: tomorrow);
  var alerts = const PrayerAlertSettings();
  for (final p in [..._order, Prayer.sunrise]) {
    alerts = alerts.withMode(p, mode);
  }
  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope for every case.
      key: UniqueKey(),
      overrides: [
        clockProvider.overrideWithValue(() => c.now),
        prayerScheduleProvider.overrideWithValue(c.schedule),
        locationSettingsProvider.overrideWith((ref) => _Loc()),
        settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
        prayerAlertSettingsProvider.overrideWith((ref) => _Alerts(alerts)),
        athanPlayingProvider.overrideWith((ref) => Stream.value(athanPlaying)),
        athanControllerProvider.overrideWithValue(_Controller()),
      ],
      child: const MaterialApp(home: Scaffold(body: PrayerScreen())),
    ),
  );
  await tester.pump();
}

/// Fails with the case's name on any layout error, and checks that no clock
/// time in the list was cut short.
void _check(WidgetTester tester, String what) {
  expect(tester.takeException(), isNull, reason: what);
  for (final p in tester.renderObjectList<RenderParagraph>(
    find.textContaining(RegExp(r'^\d+:\d\d [AP]M$')),
  )) {
    expect(
      p.didExceedMaxLines,
      isFalse,
      reason: '$what: ${p.text.toPlainText()}',
    );
    expect(p.size.width, greaterThan(0), reason: what);
  }
}

void main() {
  for (final width in [320.0, 360.0, 390.0, 430.0]) {
    testWidgets('fits a ${width.round()} px phone whichever prayer is next, '
        'with every alert mode', (tester) async {
      for (final mode in AlertMode.values) {
        for (final next in _order) {
          await _pump(tester, width, next, mode: mode);
          expect(find.text('Next'), findsOneWidget);
          _check(tester, '$next next, $mode');
        }
        await _pump(tester, width, Prayer.fajr, tomorrow: true, mode: mode);
        expect(find.textContaining('tomorrow'), findsOneWidget);
        expect(find.text('in 10 h 05 min'), findsOneWidget);
        _check(tester, "tomorrow's Fajr next, $mode");
      }
    });

    testWidgets('fits a ${width.round()} px phone while the athan plays', (
      tester,
    ) async {
      for (final next in _order) {
        await _pump(tester, width, next, athanPlaying: true);
        await tester.pump();
        expect(find.text('Stop athan'), findsOneWidget);
        _check(tester, '$next next, athan playing');
      }
      await _pump(
        tester,
        width,
        Prayer.fajr,
        tomorrow: true,
        athanPlaying: true,
      );
      await tester.pump();
      _check(tester, "tomorrow's Fajr next, athan playing");
    });
  }
}
