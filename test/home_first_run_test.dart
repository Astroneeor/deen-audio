// A first launch: nothing downloaded, nothing played, no city chosen. Home
// must get the user to recitation in one click, by streaming.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/playback_error.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/theme/app_theme.dart';
import 'package:deen_audio/features/adhkar/data/adhkar_repository.dart';
import 'package:deen_audio/features/adhkar/providers/adhkar_providers.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/home/ui/home_screen.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/recitation/providers/reciter_providers.dart';
import 'package:deen_audio/features/updates/data/update_checker.dart';
import 'package:deen_audio/features/updates/providers/update_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_render_harness.dart' show loadAppFonts;
import 'support/empty_settings_repository.dart';

class _Svc implements AudioPlayerService {
  final played = <List<Track>>[];
  int? startIndex;
  final errors = StreamController<PlaybackError?>.broadcast();

  @override
  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    played.add(tracks);
    this.startIndex = startIndex;
  }

  @override
  Stream<PlaybackError?> get playbackErrorStream => errors.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryStore implements UpdateStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

CatalogPack _reciter(String id, String name) => CatalogPack(
  id: id,
  kind: PackKind.quranReciter,
  title: name,
  sourceName: 'Example',
  sourceUrl: 'https://example.com',
  files: [
    for (final n in [1, 2, 3])
      CatalogFile(
        id: '$id-00$n',
        title: '$n. Surah',
        url: Uri.parse('https://example.com/$id/00$n.mp3'),
        fileName: '00$n.mp3',
        surahNumber: n,
      ),
  ],
);

// The catalog lists its default reciter first; by name it would come last.
final _catalog = Catalog([
  _reciter('zed', 'Zed Reciter'),
  _reciter('alpha', 'Alpha Reciter'),
]);

Future<(ProviderContainer, _Svc)> _pump(
  WidgetTester tester, {
  UpdateChecker? checker,
  List<String> opened = const [],
  Size size = const Size(1100, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final svc = _Svc();
  addTearDown(svc.errors.close);
  final container = ProviderContainer(
    overrides: [
      audioPlayerServiceProvider.overrideWithValue(svc),
      currentTrackProvider.overrideWith(
        (ref) => Stream<MediaItem?>.value(null),
      ),
      settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 1, 9)),
      tracksStreamProvider.overrideWith((ref) => Stream.value(const [])),
      catalogProvider.overrideWith((ref) async => _catalog),
      lastReadProvider.overrideWith((ref) async => (surah: 1, ayah: 1)),
      surahsProvider.overrideWith(
        (ref) => [
          Surah()
            ..number = 1
            ..name = 'الفاتحة'
            ..englishName = 'Al-Faatiha'
            ..englishNameTranslation = 'The Opening'
            ..numberOfAyahs = 7
            ..revelationType = 'Meccan',
        ],
      ),
      hisnBookProvider.overrideWith((ref) => const HisnBook([])),
      updateCheckerProvider.overrideWithValue(checker),
      linkOpenerProvider.overrideWithValue((url) async {
        opened.add(url);
        return true;
      }),
    ],
  );
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const Scaffold(body: HomeScreen()),
      ),
      for (final r in [AppRoutes.quran, AppRoutes.prayer, AppRoutes.library])
        GoRoute(path: r, builder: (_, __) => Text('page $r')),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      // The app's theme, so text is set in the app's fonts.
      child: MaterialApp.router(theme: AppTheme.night, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (container, svc);
}

void main() {
  testWidgets('Listen now streams Al-Faatiha and onward by the catalog\'s '
      'default reciter, with nothing downloaded', (tester) async {
    final (_, svc) = await _pump(tester);
    expect(find.text('Al-Faatiha'), findsWidgets);
    expect(find.text('Zed Reciter'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing); // no onboarding in the way

    await tester.tap(find.text('Listen now'));
    await tester.pump();

    final queue = svc.played.single;
    expect(svc.startIndex, 0);
    expect(queue.map((t) => t.surahNumber), ['1', '2', '3']);
    expect(queue.every((t) => t.artist == 'Zed Reciter'), isTrue);
    expect(
      queue.first.filePath,
      'https://example.com/zed/001.mp3',
      reason: 'streamed from the catalog',
    );
  });

  testWidgets('Change reciter lists the reciters and the pick is used', (
    tester,
  ) async {
    final (c, svc) = await _pump(tester);
    await tester.tap(find.text('Change reciter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha Reciter').last);
    await tester.pumpAndSettle();

    expect(c.read(defaultReciterProvider), 'Alpha Reciter');
    expect(find.text('Alpha Reciter'), findsOneWidget);
    await tester.tap(find.text('Listen now'));
    expect(svc.played.single.first.filePath, contains('/alpha/'));
  });

  testWidgets('Read opens the Quran at Al-Faatiha', (tester) async {
    final (c, _) = await _pump(tester);
    expect(find.text('Continue reading'.toUpperCase()), findsNothing);
    expect(find.text('Begin at the opening'), findsOneWidget);
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRoutes.quran}'), findsOneWidget);
    expect(c.read(selectedSurahNumberProvider), 1);
  });

  testWidgets('offline, the card says so calmly and offers to try again', (
    tester,
  ) async {
    final (_, svc) = await _pump(tester);
    await tester.tap(find.text('Listen now'));
    svc.errors.add(
      const PlaybackError(
        PlaybackErrorKind.cannotStream,
        title: '1. Surah',
        remote: true,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Recitation is streamed'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Try again'));
    expect(svc.played, hasLength(2));
  });

  group('with the real fonts', () {
    setUpAll(loadAppFonts); // real metrics: line breaks depend on them

    // 320: a phone, cards stacked. 704: the narrowest three-across (640 px
    // of content). 780: a 1000 px window beside the 220 px sidebar.
    for (final width in [320.0, 704.0, 780.0]) {
      testWidgets('offline, the whole message fits at $width px', (
        tester,
      ) async {
        final (_, svc) = await _pump(tester, size: Size(width, 900));
        await tester.tap(find.text('Listen now'));
        svc.errors.add(
          const PlaybackError(
            PlaybackErrorKind.cannotStream,
            title: '1. Surah',
            remote: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        final message = tester.renderObject<RenderParagraph>(
          find.textContaining('Recitation is streamed'),
        );
        expect(message.didExceedMaxLines, isFalse);
        expect(find.text('Change reciter'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the small links are at least 44 px tall to tap', (
      tester,
    ) async {
      final store = _MemoryStore()..values[UpdateChecker.enabledKey] = 'true';
      await _pump(
        tester,
        size: const Size(360, 900),
        checker: UpdateChecker(
          client: MockClient(
            (_) async => http.Response('{"tag_name": "v9.9.0"}', 200),
          ),
          store: store,
        ),
      );
      for (final words in [
        'Change reciter',
        'Set your city for prayer times',
        'Version 9.9.0 is available',
        'Dismiss',
      ]) {
        final target = find
            .ancestor(of: find.text(words), matching: find.byType(InkWell))
            .first;
        expect(
          tester.getSize(target).height,
          greaterThanOrEqualTo(44),
          reason: words,
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap just under "Change reciter" does not start playback', (
      tester,
    ) async {
      final (_, svc) = await _pump(tester, size: const Size(360, 900));
      final words = tester.getRect(find.text('Change reciter'));
      await tester.tapAt(words.bottomCenter + const Offset(0, 14));
      await tester.pumpAndSettle();
      expect(svc.played, isEmpty);
      expect(find.text('Alpha Reciter'), findsOneWidget); // the menu opened
    });
  });

  testWidgets('with no city set, Home asks for one and links to Prayer', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Set your city for prayer times'));
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRoutes.prayer}'), findsOneWidget);
  });

  testWidgets('a newer version is one quiet line that can be dismissed', (
    tester,
  ) async {
    final opened = <String>[];
    final store = _MemoryStore()..values[UpdateChecker.enabledKey] = 'true';
    await _pump(
      tester,
      opened: opened,
      checker: UpdateChecker(
        client: MockClient(
          (_) async => http.Response('{"tag_name": "v9.9.0"}', 200),
        ),
        store: store,
      ),
    );
    await tester.tap(find.text('Version 9.9.0 is available'));
    await tester.pump();
    expect(opened, ['https://github.com/Astroneeor/deen-audio/releases']);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.text('Version 9.9.0 is available'), findsNothing);
    expect(store.values[UpdateChecker.dismissedKey], '9.9.0');
  });

  testWidgets('a first launch asks nobody about updates', (tester) async {
    var requests = 0;
    await _pump(
      tester,
      checker: UpdateChecker(
        client: MockClient((_) async {
          requests++;
          return http.Response('{"tag_name": "v9.9.0"}', 200);
        }),
        store: _MemoryStore(),
      ),
    );
    expect(requests, 0);
    expect(find.textContaining('is available'), findsNothing);
  });

  testWidgets('with no update check (web, store builds) there is no line', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.textContaining('is available'), findsNothing);
  });
}
