// The platform seam: what each platform can do, and the screens that read it.
import 'dart:convert';

import 'package:deen_audio/core/audio/audio_providers.dart';
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/notifications/alert_notifier.dart';
import 'package:deen_audio/core/notifications/notification_providers.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/core/platform/web_host.dart';
import 'package:deen_audio/core/platform/web_host_scope.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/library/data/library_scanner.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/library/ui/library_empty_state.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:deen_audio/features/settings/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/downloads_screen_harness.dart';
import 'support/test_database.dart';

class _FakeScanner implements LibraryScanner {
  @override
  Future<String?> getLastFolder() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _phone = PlatformCapabilities.web(keyboard: false);

Map<String, Object?> _hadithPack(String id, String title, String format) => {
  'id': id,
  'kind': 'hadithCollection',
  'title': title,
  'sourceName': 'Example Source',
  'sourceUrl': 'https://example.com/$id',
  'version': '1.0.0',
  'attribution': 'Example Source',
  'language': 'ar',
  'format': format,
  'files': [
    {
      'id': '$id-file',
      'title': 'Texts',
      'url': 'https://example.com/$id.dat',
      'sizeBytes': 8,
      'fileName': '$id.dat',
    },
  ],
};

/// One pack a browser can fetch and one it cannot (HadeethEnc's CSV host
/// sends no cross-origin header).
final _hadithCatalog = Catalog.parse(
  jsonEncode({
    'version': 1,
    'packs': [
      _hadithPack('enc', 'Translated Encyclopedia', 'hadeethenc-csv'),
      _hadithPack('ara', 'Arabic Collection', 'fawaz-edition'),
    ],
  }),
);

Future<void> _pumpSettings(
  WidgetTester tester,
  AppDatabase db,
  List<Override> overrides,
) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      authSessionProvider.overrideWithValue(
        const LocalAuthSession(deviceId: 'device-1'),
      ),
      libraryScannerProvider.overrideWithValue(_FakeScanner()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.runAsync(() async {
    await container.read(locationSettingsProvider.notifier).loaded;
    await container.read(quranFontSizeProvider.notifier).loaded;
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  group('PlatformCapabilities', () {
    test('a desktop build can do everything', () {
      for (final os in [
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.macOS,
      ]) {
        final c = PlatformCapabilities.of(web: false, os: os);
        expect(c.isWeb, isFalse);
        expect(c.hasTray, isTrue);
        expect(c.hasWindowControl, isTrue);
        expect(c.canScanFolders, isTrue);
        expect(c.canPickFiles, isTrue);
        expect(c.canDownloadFiles, isTrue);
        expect(c.hasLocalNotifications, isTrue);
        expect(c.hasKeyboardShortcuts, isTrue);
        expect(c.hasLogFolder, isTrue);
        expect(c.honoursVolume, isTrue);
      }
    });

    test('volume: only an iOS browser ignores it; the web has no log', () {
      PlatformCapabilities web(TargetPlatform os) =>
          PlatformCapabilities.of(web: true, os: os);
      expect(web(TargetPlatform.iOS).honoursVolume, isFalse);
      expect(web(TargetPlatform.android).honoursVolume, isTrue);
      expect(web(TargetPlatform.linux).honoursVolume, isTrue);
      expect(web(TargetPlatform.iOS).hasLogFolder, isFalse);
      expect(web(TargetPlatform.linux).hasLogFolder, isFalse);

      final c = ProviderContainer(
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            web(TargetPlatform.iOS),
          ),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(volumeControlSupportedProvider), isFalse);
    });

    test('the web app has no shell, folders, audio downloads or alerts', () {
      final c = PlatformCapabilities.of(web: true, os: TargetPlatform.iOS);
      expect(c.isWeb, isTrue);
      expect(c.hasTray, isFalse);
      expect(c.hasWindowControl, isFalse);
      expect(c.canScanFolders, isFalse);
      expect(c.canPickFiles, isFalse);
      expect(c.canDownloadFiles, isFalse);
      expect(c.hasLocalNotifications, isFalse);
    });

    test('keyboard shortcuts: a desktop browser yes, a phone no', () {
      bool keys(TargetPlatform os) =>
          PlatformCapabilities.of(web: true, os: os).hasKeyboardShortcuts;
      expect(keys(TargetPlatform.iOS), isFalse);
      expect(keys(TargetPlatform.android), isFalse);
      expect(keys(TargetPlatform.linux), isTrue);
      expect(keys(TargetPlatform.macOS), isTrue);
      expect(keys(TargetPlatform.windows), isTrue);
    });

    test('the provider gives the desktop set in a desktop build', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(platformCapabilitiesProvider).hasTray, isTrue);
      expect(c.read(databaseStorageProvider), isNull);
    });
  });

  group('describeWebStorage', () {
    test('names each storage drift can pick', () {
      expect(describeWebStorage('opfsShared').label, contains('OPFS'));
      expect(describeWebStorage('opfsLocks').label, contains('OPFS'));
      expect(
        describeWebStorage('sharedIndexedDb').label,
        contains('IndexedDB'),
      );
      expect(
        describeWebStorage('unsafeIndexedDb').label,
        contains('IndexedDB'),
      );
      expect(describeWebStorage('opfsLocks').persistent, isTrue);
      expect(describeWebStorage('sharedIndexedDb').persistent, isTrue);
    });

    test('memory-only storage is called out as not kept', () {
      final s = describeWebStorage('inMemory');
      expect(s.persistent, isFalse);
      expect(s.label, contains('nothing is kept'));
    });

    test('an unknown mode is shown as it is rather than hidden', () {
      expect(describeWebStorage('somethingNew').label, 'somethingNew');
    });
  });

  group('Settings', () {
    late AppDatabase db;
    setUp(() => db = testDatabase());
    tearDown(() => db.close());

    testWidgets('desktop: tray and library folder, no storage line', (
      tester,
    ) async {
      await _pumpSettings(tester, db, const []);
      expect(find.text('Keep running in tray'), findsOneWidget);
      expect(find.text('Choose folder'), findsOneWidget);
      expect(find.text('Choose a file…'), findsOneWidget);
      expect(find.text('Storage'), findsNothing);
    });

    testWidgets('web: no tray, folder or file picking; storage is shown', (
      tester,
    ) async {
      await _pumpSettings(tester, db, [
        platformCapabilitiesProvider.overrideWithValue(_phone),
        databaseStorageProvider.overrideWithValue(
          describeWebStorage('sharedIndexedDb'),
        ),
      ]);
      expect(find.text('Keep running in tray'), findsNothing);
      expect(find.text('Choose folder'), findsNothing);
      expect(find.text('Choose a file…'), findsNothing);
      expect(find.textContaining('Download athan'), findsNothing);
      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('Browser database (IndexedDB)'), findsOneWidget);
    });
  });

  group('Downloads', () {
    // Reconciled at integration: the web team's copy said recitation was
    // not available (nothing streamed then); the audio team's streaming is
    // merged now, so the shelf says where it plays and that it is not kept.
    testWidgets('web: no reciter packs to download; recitation is streamed', (
      tester,
    ) async {
      await pumpDownloadsScreen(
        tester,
        overrides: [platformCapabilitiesProvider.overrideWithValue(_phone)],
      );
      expect(find.text('Test Reciter'), findsNothing);
      expect(find.text('Download all'), findsNothing);
      expect(find.textContaining('not available'), findsNothing);
      expect(
        find.textContaining('Recitation is streamed in the web app'),
        findsOneWidget,
      );
      expect(find.textContaining('needs the desktop app'), findsOneWidget);
    });

    testWidgets('web: a hadith pack whose host refuses browsers is left out', (
      tester,
    ) async {
      await pumpDownloadsScreen(
        tester,
        catalog: _hadithCatalog,
        overrides: [platformCapabilitiesProvider.overrideWithValue(_phone)],
      );
      await tester.tap(find.text('Hadith'));
      await tester.pumpAndSettle();
      expect(find.text('Arabic Collection'), findsOneWidget);
      expect(find.text('Translated Encyclopedia'), findsNothing);
    });

    testWidgets('desktop: every hadith pack is offered', (tester) async {
      await pumpDownloadsScreen(tester, catalog: _hadithCatalog);
      await tester.tap(find.text('Hadith'));
      await tester.pumpAndSettle();
      expect(find.text('Arabic Collection'), findsOneWidget);
      expect(find.text('Translated Encyclopedia'), findsOneWidget);
    });
  });

  group('Library', () {
    Future<void> pumpEmpty(WidgetTester tester, PlatformCapabilities caps) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [platformCapabilitiesProvider.overrideWithValue(caps)],
            child: const MaterialApp(
              home: Scaffold(body: LibraryEmptyState(isScanning: false)),
            ),
          ),
        );

    testWidgets('web: the empty library says where recitation plays', (
      tester,
    ) async {
      await pumpEmpty(tester, _phone);
      expect(find.textContaining('not available'), findsNothing);
      expect(
        find.textContaining('Recitation is streamed in the web app'),
        findsOneWidget,
      );
      expect(find.text('Choose a folder'), findsNothing);
      expect(find.text('Browse downloads'), findsNothing);
    });

    testWidgets('desktop: folder and downloads are offered', (tester) async {
      await pumpEmpty(tester, PlatformCapabilities.desktop);
      expect(find.text('Choose a folder'), findsOneWidget);
      expect(find.text('Browse downloads'), findsOneWidget);
    });
  });

  group('alertNotifierProvider', () {
    test('without local notifications nothing touches the platform', () async {
      final c = ProviderContainer(
        overrides: [platformCapabilitiesProvider.overrideWithValue(_phone)],
      );
      addTearDown(c.dispose);
      final n = c.read(alertNotifierProvider);
      expect(n, isA<SilentAlertNotifier>());
      expect(await n.init(), isFalse);
      await n.show(const AppNotification(id: 1, title: 't', body: 'b'));
      await n.cancel(1);
    });
  });

  group('WebHostScope', () {
    Future<void> pump(WidgetTester tester, WebHost host) => tester.pumpWidget(
      ProviderScope(
        overrides: [webHostProvider.overrideWithValue(host)],
        child: MaterialApp(
          builder: (context, child) => WebHostScope(child: child!),
          home: Builder(
            builder: (context) => const SizedBox.expand(child: Text('content')),
          ),
        ),
      ),
    );

    testWidgets('desktop: adds nothing', (tester) async {
      await pump(tester, WebHost.none);
      expect(find.byType(UpdateReadyLine), findsNothing);
      expect(find.byType(Padding), findsNothing);
    });

    // The insets reach MediaQuery (not a Padding around the app), so the
    // shell's bars can paint under the notch and home indicator while
    // SafeArea keeps their content clear of them.
    testWidgets('gives SafeArea the notch and home-indicator insets', (
      tester,
    ) async {
      final insets = ValueNotifier(EdgeInsets.zero);
      late EdgeInsets seen;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            webHostProvider.overrideWithValue(WebHost(safeArea: insets)),
          ],
          child: MaterialApp(
            builder: (context, child) => WebHostScope(child: child!),
            home: Builder(
              builder: (context) {
                seen = MediaQuery.paddingOf(context);
                return const ColoredBox(
                  key: ValueKey('edge'),
                  color: Color(0xFF000000),
                  child: SafeArea(
                    child: SizedBox.expand(child: Text('content')),
                  ),
                );
              },
            ),
          ),
        ),
      );
      expect(seen, EdgeInsets.zero);
      expect(tester.getRect(find.text('content')).top, 0);

      insets.value = const EdgeInsets.only(top: 47, bottom: 34);
      await tester.pump();
      expect(seen, const EdgeInsets.only(top: 47, bottom: 34));
      expect(tester.getRect(find.text('content')).top, 47);
      expect(tester.getRect(find.byType(SizedBox).last).bottom, 600 - 34);
      // Backgrounds still reach the edges of the screen.
      expect(
        tester.getRect(find.byKey(const ValueKey('edge'))),
        const Rect.fromLTWH(0, 0, 800, 600),
      );
    });

    testWidgets('the update line sits above the home indicator', (
      tester,
    ) async {
      await pump(
        tester,
        WebHost(
          safeArea: ValueNotifier(const EdgeInsets.only(bottom: 34)),
          updateReady: ValueNotifier(true),
        ),
      );
      expect(
        tester.getRect(find.textContaining('Update ready')).bottom,
        lessThanOrEqualTo(600 - 34),
      );
      expect(tester.getRect(find.byType(UpdateReadyLine)).bottom, 600);
    });

    testWidgets('a waiting update shows one line; tapping it reloads', (
      tester,
    ) async {
      final ready = ValueNotifier(false);
      var reloads = 0;
      await pump(
        tester,
        WebHost(updateReady: ready, applyUpdate: () => reloads++),
      );
      expect(find.byType(UpdateReadyLine), findsNothing);

      ready.value = true;
      await tester.pump();
      expect(find.textContaining('Update ready'), findsOneWidget);
      await tester.tap(find.byType(UpdateReadyLine));
      expect(reloads, 1);
    });
  });
}
