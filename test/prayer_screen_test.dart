import 'package:adhan/adhan.dart';
import 'package:deen_audio/features/prayer/data/city_index.dart';
import 'package:deen_audio/features/prayer/providers/city_providers.dart';
import 'package:deen_audio/features/prayer/data/athan_controller.dart';
import 'package:deen_audio/features/prayer/data/prayer_alert_settings.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';
import 'package:deen_audio/features/prayer/providers/athan_providers.dart';
import 'package:deen_audio/features/prayer/providers/athan_settings_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/prayer/ui/prayer_screen.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/empty_settings_repository.dart';
import 'support/recording_settings_repository.dart';

class _FixedLocation extends LocationNotifier {
  _FixedLocation(LocationSettings settings) : super(EmptySettingsRepository()) {
    state = settings;
  }
}

const _makkah = LocationSettings(
    latitude: 21.4225, longitude: 39.8262, calculationMethod: 'ummAlQura');

DayPrayerTimes _makkahTimes(DateTime day) => DayPrayerTimes.calculate(
    Coordinates(_makkah.latitude!, _makkah.longitude!),
    CalculationMethod.umm_al_qura.getParameters(),
    day);

class _Controller implements AthanController {
  int stops = 0;
  @override
  Future<void> stop() async => stops++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(
  WidgetTester tester, {
  required LocationSettings location,
  required DateTime now,
  RecordingSettingsRepository? settings,
  bool athanPlaying = false,
  _Controller? controller,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      cityIndexProvider.overrideWith((ref) async => CityIndex.parse(
          '@CA\tCanada\nCalgary\t\t\tCA\t51.05\t-114.09\n')),
      clockProvider.overrideWithValue(() => now),
      locationSettingsProvider.overrideWith((ref) => _FixedLocation(location)),
      settingsRepositoryProvider
          .overrideWithValue(settings ?? RecordingSettingsRepository()),
      athanPlayingProvider.overrideWith((ref) => Stream.value(athanPlaying)),
      athanControllerProvider.overrideWithValue(controller ?? _Controller()),
    ],
    child: const MaterialApp(home: Scaffold(body: PrayerScreen())),
  ));
  await tester.pump();
}

/// The row (name + optional badge + time + bell) for a prayer name: the
/// second Row above the name (the first holds just the name and the badge).
Finder _row(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(Row)).at(1);

void main() {
  testWidgets(
      'without a location it asks for a city, in place, and shows the times '
      'once one is picked', (tester) async {
    await _pump(tester,
        location: const LocationSettings(), now: DateTime(2026, 3, 10, 12));
    expect(find.text('Set your city for prayer times'), findsOneWidget);
    expect(find.textContaining('coordinates in Settings → Prayer'), findsNothing);
    expect(find.text('Fajr'), findsNothing);

    await tester.enterText(find.byType(TextField), 'calg');
    await tester.pump();
    await tester.tap(find.text('Calgary, Canada'));
    await tester.pump();

    expect(find.text('Set your city for prayer times'), findsNothing);
    expect(find.text('Fajr'), findsOneWidget);
    // The place and the method are named, so a wrong one is noticed; the
    // method is the country's usual one, as nothing was chosen before.
    expect(find.text('Calgary, Canada · North America (ISNA)'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(
        find.textContaining(
            'Times are calculated with the North America (ISNA) method'),
        findsOneWidget);
    expect(find.textContaining('Follow your mosque'), findsOneWidget);
  });

  testWidgets('typed coordinates are shown with their hemispheres',
      (tester) async {
    await _pump(tester, location: _makkah, now: DateTime(2026, 3, 10, 12));
    expect(find.textContaining('21.42° N, 39.83° E · Umm al-Qura (Makkah)'), findsOneWidget);
  });

  testWidgets('a polar location is reported as such, not as "not set"',
      (tester) async {
    await _pump(tester,
        location: const LocationSettings(latitude: 78.22, longitude: 15.65),
        now: DateTime(2026, 6, 21, 12));
    expect(find.text('Location not set'), findsNothing);
    expect(find.text('Prayer times unavailable here'), findsOneWidget);
    expect(find.textContaining('from North'), findsOneWidget);
  });

  testWidgets('badges the next prayer during the day', (tester) async {
    final today = _makkahTimes(DateTime(2026, 3, 10));
    await _pump(tester,
        location: _makkah, now: today.dhuhr.add(const Duration(minutes: 10)));

    // "Next", or "Next · tomorrow" on a machine far enough west of Makkah
    // that this Asr falls on its next calendar day.
    expect(
        find.descendant(
            of: _row('Asr'), matching: find.textContaining('Next')),
        findsOneWidget);
    expect(find.textContaining('Next'), findsOneWidget);
  });

  testWidgets('after Isha, Fajr is badged as next', (tester) async {
    final today = _makkahTimes(DateTime(2026, 3, 10));
    await _pump(tester,
        location: _makkah, now: today.isha.add(const Duration(minutes: 10)));

    expect(
        find.descendant(
            of: _row('Fajr'), matching: find.textContaining('Next')),
        findsOneWidget);
  });

  testWidgets('shows the next prayer with a countdown and its alert',
      (tester) async {
    final today = _makkahTimes(DateTime(2026, 3, 10));
    await _pump(tester,
        location: _makkah,
        now: today.asr.subtract(const Duration(hours: 1, minutes: 5)));
    expect(find.text('NEXT PRAYER'), findsOneWidget);
    expect(find.text('in 1 h 05 min'), findsOneWidget);
    expect(find.textContaining('Notification at'), findsOneWidget);
    expect(find.text('Stop athan'), findsNothing);
  });

  testWidgets('a bell click cycles the mode and saves it', (tester) async {
    final settings = RecordingSettingsRepository();
    await _pump(tester,
        location: _makkah, now: DateTime(2026, 3, 10, 12), settings: settings);
    final fajrBell = find.descendant(
        of: _row('Fajr'), matching: find.byType(TextButton));
    expect(find.descendant(of: fajrBell, matching: find.text('Notify')),
        findsOneWidget);
    // Sunrise is off by default.
    expect(
        find.descendant(of: _row('Sunrise'), matching: find.text('Off')),
        findsOneWidget);

    for (final expected in ['Chime', 'Athan', 'Off', 'Notify']) {
      await tester.tap(fajrBell);
      await tester.pump();
      expect(find.descendant(of: fajrBell, matching: find.text(expected)),
          findsOneWidget, reason: expected);
    }
    final saved = PrayerAlertSettings.fromJson(
        settings.values[prayerAlertsKey] as Map<String, dynamic>);
    expect(saved.modeOf(Prayer.fajr), AlertMode.silent);
    expect(settings.writes, hasLength(4));
  });

  testWidgets('the bells are reachable by keyboard', (tester) async {
    await _pump(tester, location: _makkah, now: DateTime(2026, 3, 10, 12));
    final fajrBell = find.descendant(
        of: _row('Fajr'), matching: find.byType(TextButton));
    Focus.of(tester.element(find.descendant(
            of: fajrBell, matching: find.text('Notify'))))
        .requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.descendant(of: fajrBell, matching: find.text('Chime')),
        findsOneWidget);
  });

  testWidgets('while the athan plays, Stop athan stops it', (tester) async {
    final controller = _Controller();
    await _pump(tester,
        location: _makkah,
        now: DateTime(2026, 3, 10, 12),
        athanPlaying: true,
        controller: controller);
    await tester.pump();
    await tester.tap(find.text('Stop athan'));
    expect(controller.stops, 1);
  });

  testWidgets('says plainly that alerts need the app running', (tester) async {
    await _pump(tester, location: _makkah, now: DateTime(2026, 3, 10, 12));
    expect(find.textContaining('only while Deen Audio is running'),
        findsOneWidget);
  });

  testWidgets('says plainly that the qiblah diagram is not a live compass',
      (tester) async {
    await _pump(tester, location: _makkah, now: DateTime(2026, 3, 10, 12));
    expect(find.textContaining('not a live compass'), findsOneWidget);
  });

  testWidgets('does not overflow in a narrow content area', (tester) async {
    tester.view.physicalSize = const Size(420, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = _makkahTimes(DateTime(2026, 3, 10));
    await _pump(tester,
        location: _makkah, now: today.isha.add(const Duration(minutes: 10)));
    expect(tester.takeException(), isNull);

    await _pump(tester,
        location: const LocationSettings(), now: DateTime(2026, 3, 10, 12));
    expect(tester.takeException(), isNull);
  });
}
