import 'package:deen_audio/core/config/app_info.dart';
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/features/library/data/library_scanner.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:deen_audio/features/settings/ui/settings_screen.dart';
import 'package:deen_audio/features/updates/data/update_checker.dart';
import 'package:deen_audio/features/updates/providers/update_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/recording_settings_repository.dart';
import 'support/test_database.dart';

class _MemoryStore implements UpdateStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class _FakeScanner implements LibraryScanner {
  @override
  Future<String?> getLastFolder() async => '/home/u/HalalAudio';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<ProviderContainer> _pumpSettings(WidgetTester tester, AppDatabase db,
    {Object? savedLocation,
    SettingsRepository? repo,
    List<Override> overrides = const []}) async {
  final container = ProviderContainer(overrides: [
    // No update check unless a test brings its own.
    updateCheckerProvider.overrideWithValue(null),
    ...overrides,
    if (repo != null) settingsRepositoryProvider.overrideWithValue(repo),
    appDatabaseProvider.overrideWithValue(db),
    authSessionProvider
        .overrideWithValue(const LocalAuthSession(deviceId: 'device-1')),
    libraryScannerProvider.overrideWithValue(_FakeScanner()),
  ]);
  addTearDown(container.dispose);
  // Drift's queries run in the real zone, so seed and load the settings
  // there before the widgets first read them.
  await tester.runAsync(() async {
    if (savedLocation != null) {
      await container
          .read(settingsRepositoryProvider)
          .write('prayer.location', savedLocation);
    }
    await container.read(locationSettingsProvider.notifier).loaded;
    await container.read(quranFontSizeProvider.notifier).loaded;
  });
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
  ));
  await tester.pump();
  await tester.pump();
  return container;
}

String _fieldText(WidgetTester tester, String label) => tester
    .widget<TextField>(find.widgetWithText(TextField, label))
    .controller!
    .text;

void main() {
  late AppDatabase db;
  setUp(() => db = testDatabase());
  tearDown(() => db.close());

  testWidgets(
      'shows the saved location when Settings is the first screen '
      'to read it', (tester) async {
    await _pumpSettings(tester, db, savedLocation: {
      'latitude': 21.3891,
      'longitude': 39.8579,
      'calculationMethod': 'ummAlQura',
    });

    expect(_fieldText(tester, 'Latitude'), '21.3891');
    expect(_fieldText(tester, 'Longitude'), '39.8579');
    expect(find.text('Umm al-Qura (Makkah)'), findsOneWidget);
  });

  testWidgets('rejects invalid coordinates and saves valid ones',
      (tester) async {
    // Saving writes in the fake-async zone, which a real database cannot
    // complete, so a recording fake stands in for the repository.
    final repo = RecordingSettingsRepository();
    // Tall enough that the Prayer section is on screen without scrolling.
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = await _pumpSettings(tester, db, repo: repo);

    // Coordinates are the fallback, behind the city search.
    expect(find.widgetWithText(TextField, 'Latitude'), findsNothing);
    await tester.tap(find.text('Enter coordinates manually'));
    await tester.pump();

    await tester.enterText(find.widgetWithText(TextField, 'Latitude'), '95');
    await tester.enterText(find.widgetWithText(TextField, 'Longitude'), '10');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.textContaining('Enter valid coordinates'), findsOneWidget);
    expect(container.read(locationSettingsProvider).hasLocation, isFalse);
    expect(repo.writes.where((w) => w.$1 == 'prayer.location'), isEmpty);

    await tester.enterText(
        find.widgetWithText(TextField, 'Latitude'), ' 51.50735 ');
    await tester.enterText(
        find.widgetWithText(TextField, 'Longitude'), '-0.12776');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.textContaining('Enter valid coordinates'), findsNothing);
    final loc = container.read(locationSettingsProvider);
    expect(loc.latitude, 51.50735);
    expect(loc.longitude, -0.12776);
    // What the user typed is not reformatted under their cursor.
    expect(_fieldText(tester, 'Longitude'), '-0.12776');

    final saved = repo.writes.where((w) => w.$1 == 'prayer.location').toList();
    expect(saved, hasLength(1));
    final json = saved.single.$2! as Map;
    expect(json['latitude'], 51.50735);
    expect(json['longitude'], -0.12776);
  });

  testWidgets('a corrupt saved method does not break the method dropdown',
      (tester) async {
    await _pumpSettings(tester, db, savedLocation: {
      'latitude': 1,
      'longitude': 2,
      'calculationMethod': 'bogus'
    });

    expect(tester.takeException(), isNull);
    expect(find.text('Muslim World League'), findsOneWidget);
  });

  testWidgets('the folder button changes the folder rather than "rescanning"',
      (tester) async {
    await _pumpSettings(tester, db);
    expect(find.text('HalalAudio'), findsOneWidget);
    expect(find.text('Change folder'), findsOneWidget);
  });

  testWidgets('Sources & licences credits every content source, with links',
      (tester) async {
    final opened = <String>[];
    var canOpen = true;
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pumpSettings(tester, db, overrides: [
      linkOpenerProvider.overrideWithValue((url) async {
        opened.add(url);
        return canOpen;
      }),
    ]);
    // About itself stays short: the sources are one click away.
    expect(find.text('Quran text'), findsNothing);
    await tester.tap(find.text('Sources & licences'));
    await tester.pumpAndSettle();

    for (final label in [
      'Quran text',
      'Translation',
      'Arabic font',
      'Recitations',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.textContaining('Tanzil Project, Uthmani text'), findsOneWidget);
    expect(find.textContaining('CC BY 3.0, unmodified'), findsOneWidget);
    expect(find.textContaining('Saheeh International, via tanzil.net'),
        findsOneWidget);
    expect(find.textContaining('Amiri Quran'), findsOneWidget);
    expect(find.textContaining('SIL Open Font License'), findsOneWidget);
    expect(find.textContaining('QuranicAudio.com'), findsOneWidget);
    expect(find.textContaining('personal use only'), findsOneWidget);
    expect(find.text('https://tanzil.net'), findsOneWidget);
    for (final source in [
      'Quran data provided by Quran Foundation',
      'Hisn al-Muslim',
      'وقف لله تعالى',
      'HadeethEnc.com',
      'fawazahmed0/hadith-api (Unlicense)',
      'Noto Naskh Arabic',
      'GeoNames · CC BY 4.0',
    ]) {
      expect(find.textContaining(source), findsOneWidget, reason: source);
    }
    expect(find.text('Open-source licences'), findsOneWidget);

    // A link opens in the browser...
    await tester.tap(find.text('https://tanzil.net'));
    await tester.pump();
    expect(opened, ['https://tanzil.net']);
    expect(copied, isEmpty);

    // ...and is copied where no browser can be started.
    canOpen = false;
    await tester.tap(find.text('https://tanzil.net'));
    await tester.pump();
    expect(copied, ['https://tanzil.net']);
    expect(find.text('Copied https://tanzil.net'), findsOneWidget);
  });

  testWidgets('About shows the real version and no build jargon',
      (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <String>[];
    await _pumpSettings(tester, db, overrides: [
      linkOpenerProvider.overrideWithValue((url) async {
        opened.add(url);
        return true;
      }),
    ]);

    expect(find.text(AppInfo.version), findsOneWidget);
    expect(find.textContaining('Phase 5'), findsNothing);
    expect(find.textContaining('Riverpod'), findsNothing);
    // No checker in this build (as on web and store builds): no switch.
    expect(find.text('Check for updates'), findsNothing);

    await tester.tap(find.text('Send feedback'));
    await tester.pump();
    expect(opened, ['https://github.com/Astroneeor/deen-audio/issues']);
  });

  testWidgets('the update check is off until turned on; a newer version is '
      'then a quiet link', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <String>[];
    final store = _MemoryStore();
    var requests = 0;
    await _pumpSettings(tester, db, overrides: [
      updateCheckerProvider.overrideWithValue(UpdateChecker(
        client: MockClient((_) async {
          requests++;
          return http.Response('{"tag_name": "v9.9.0"}', 200);
        }),
        store: store,
      )),
      linkOpenerProvider.overrideWithValue((url) async {
        opened.add(url);
        return true;
      }),
    ]);
    await tester.pumpAndSettle();
    // Nothing is asked of GitHub before the user says so.
    expect(requests, 0);
    expect(find.text('Version 9.9.0 is available'), findsNothing);

    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    expect(store.values[UpdateChecker.enabledKey], 'true');
    expect(requests, 1);

    await tester.tap(find.text('Version 9.9.0 is available'));
    await tester.pump();
    expect(opened, ['https://github.com/Astroneeor/deen-audio/releases']);

    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    expect(store.values[UpdateChecker.enabledKey], 'false');
    expect(find.text('Version 9.9.0 is available'), findsNothing);
  });

  testWidgets('does not overflow in a narrow content area', (tester) async {
    tester.view.physicalSize = const Size(420, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pumpSettings(tester, db);

    expect(tester.takeException(), isNull);
  });
}
