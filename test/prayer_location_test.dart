// Choosing where prayer times are for: a city from the bundled list, or the
// device's own position where the platform can give one.
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/prayer/data/city_index.dart';
import 'package:deen_audio/features/prayer/providers/city_providers.dart';
import 'package:deen_audio/features/prayer/ui/city_picker.dart';
import 'package:deen_audio/features/settings/providers/location_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recording_settings_repository.dart';

final _index = CityIndex.parse(
  '@CA\tCanada\n@SA\tSaudi Arabia\n'
  'Calgary\t\tAlberta\tCA\t51.05\t-114.09\n'
  'Makkah\t\t\tSA\t21.43\t39.83\n',
);

ProviderContainer _container({
  DevicePosition? Function()? position,
  PlatformCapabilities? caps,
}) {
  final c = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(
        RecordingSettingsRepository(),
      ),
      cityIndexProvider.overrideWith((ref) async => _index),
      if (caps != null) platformCapabilitiesProvider.overrideWithValue(caps),
      if (position != null)
        deviceLocatorProvider.overrideWithValue(() async => position()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('a city sets the place, its name and its country\'s usual method', () async {
    final c = _container();
    final calgary = _index.search('calgary').single;
    await c.read(locationActionsProvider).chooseCity(calgary);
    final loc = c.read(locationSettingsProvider);
    expect((loc.latitude, loc.longitude), (51.05, -114.09));
    expect(loc.placeLabel, calgary.label);
    expect(loc.calculationMethod, 'northAmerica');
    expect(loc.methodChosen, isFalse);
  });

  test('a method the user chose is kept when the city changes', () async {
    final c = _container();
    await c.read(locationSettingsProvider.notifier).setMethod('karachi');
    await c
        .read(locationActionsProvider)
        .chooseCity(_index.search('makkah').single);
    final loc = c.read(locationSettingsProvider);
    expect(loc.calculationMethod, 'karachi');
    expect(loc.placeName, contains('Makkah'));
  });

  test('the device position is rounded and named after the nearest city', () async {
    final c = _container(
      position: () => (latitude: 51.04471, longitude: -114.07193),
    );
    expect(await c.read(locationActionsProvider).useDeviceLocation(), isTrue);
    final loc = c.read(locationSettingsProvider);
    expect((loc.latitude, loc.longitude), (51.04, -114.07));
    expect(loc.placeName, startsWith('Near Calgary'));
    expect(loc.calculationMethod, 'northAmerica');
  });

  test('a refused position changes nothing', () async {
    final c = _container(position: () => null);
    expect(await c.read(locationActionsProvider).useDeviceLocation(), isFalse);
    expect(c.read(locationSettingsProvider).hasLocation, isFalse);
  });

  test('a saved location from before place names still reads', () {
    final old = LocationSettings.fromJson({
      'latitude': 21.4225,
      'longitude': 39.8262,
      'calculationMethod': 'ummAlQura',
    });
    expect(old.placeName, isNull);
    expect(old.placeLabel, '21.42° N, 39.83° E');
    expect(old.methodChosen, isTrue, reason: 'it came from the dropdown');
    expect(const LocationSettings().placeLabel, isNull);
    expect(
      LocationSettings.fromJson({'placeName': 7, 'methodChosen': 'x'}),
      isA<LocationSettings>().having((l) => l.placeName, 'place', isNull),
    );
    const here = LocationSettings(
      latitude: -33.87,
      longitude: 151.21,
      placeName: 'Sydney, Australia',
      methodChosen: true,
    );
    final back = LocationSettings.fromJson(here.toJson());
    expect(back.placeName, 'Sydney, Australia');
    expect(back.methodChosen, isTrue);
  });

  test('only the web app can ask the device where it is, and it never '
      'looks for updates itself', () {
    final desktop = PlatformCapabilities.of(
      web: false,
      os: TargetPlatform.linux,
    );
    const web = PlatformCapabilities.web(keyboard: true);
    expect((desktop.hasGeolocation, desktop.canCheckForUpdates), (false, true));
    expect((web.hasGeolocation, web.canCheckForUpdates), (true, false));
  });

  Future<ProviderContainer> pumpPicker(
    WidgetTester tester, {
    PlatformCapabilities? caps,
    DevicePosition? Function()? position,
  }) async {
    final c = _container(caps: caps, position: position);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: CityPicker())),
        ),
      ),
    );
    await tester.pump();
    return c;
  }

  testWidgets('typing a city offers it; desktop has no Use my location', (
    tester,
  ) async {
    final c = await pumpPicker(tester);
    expect(find.text('Use my location'), findsNothing);
    await tester.enterText(find.byType(TextField), 'mecca');
    await tester.pump();
    await tester.tap(find.text('Makkah, Saudi Arabia'));
    await tester.pump();
    expect(c.read(locationSettingsProvider).placeName, 'Makkah, Saudi Arabia');
    expect(c.read(locationSettingsProvider).calculationMethod, 'ummAlQura');
  });

  testWidgets('on the web, Use my location asks the browser; a refusal is '
      'said in a line', (tester) async {
    DevicePosition? at;
    final c = await pumpPicker(
      tester,
      caps: const PlatformCapabilities.web(keyboard: false),
      position: () => at,
    );
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(c.read(locationSettingsProvider).hasLocation, isFalse);
    expect(find.textContaining('Search for your city'), findsWidgets);
    expect(find.byType(Dialog), findsNothing);

    at = (latitude: 21.42, longitude: 39.83);
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(c.read(locationSettingsProvider).placeName, startsWith('Near Makkah'));
  });
}
