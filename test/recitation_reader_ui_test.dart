// The reader while reciting: the controls, the calm prompt when a surah is
// not downloaded, the marked ayah, tap-to-seek, and the default reciter.
import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/ui/ayah_reader.dart';
import 'package:deen_audio/features/quran/ui/ayah_tile.dart';
import 'package:deen_audio/features/recitation/providers/hifz_controller.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:deen_audio/features/recitation/providers/reciter_providers.dart';
import 'package:deen_audio/features/settings/ui/reciter_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recitation_harness.dart';

class _QuranRepo implements QuranRepository {
  @override
  Future<void> saveLastRead(int surahNumber, int ayahNumber) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _quran = <Override>[
  quranRepositoryProvider.overrideWithValue(_QuranRepo()),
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
  currentAyahsProvider.overrideWith(
    (ref) => [
      for (var i = 1; i <= 7; i++)
        Ayah()
          ..surahNumber = 1
          ..ayahNumber = i
          ..arabicText = 'آية $i'
          ..translation = 'Ayah $i',
    ],
  ),
  bookmarkedAyahsProvider.overrideWith((ref) => <int>{}),
];

Future<RecitationHarness> _pump(
  WidgetTester tester,
  List<Track> tracks, {
  bool timings = true,
  List<Override> overrides = const [],
  Widget child = const AyahReader(),
}) async {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = RecitationHarness(tracks, extra: [..._quran, ...overrides]);
  addTearDown(h.dispose);
  if (timings) await tester.runAsync(() => h.saveTimings(fatihaTimings()));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(home: Scaffold(body: child)),
    ),
  );
  await tester.runAsync(h.ready);
  await _settle(tester);
  return h;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

AyahTile _tile(WidgetTester tester, int ayah) => tester.widget<AyahTile>(
  find.byWidgetPredicate((w) => w is AyahTile && w.ayah.ayahNumber == ayah),
);

void main() {
  testWidgets('a surah that is not downloaded plays by streaming', (
    tester,
  ) async {
    final h = await _pump(tester, [quranTrack(2)], timings: false);
    expect(find.text('Streaming · Download to keep offline'), findsOneWidget);
    expect(find.text('Open Downloads'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(h.audio.calls, ['playQueue']);
    expect(
      h.audio.queue![h.audio.startIndex!].filePath,
      'https://example.com/audio/001.mp3',
    );
  });

  testWidgets('where audio cannot be kept (web) the strip offers no download', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      [quranTrack(2)],
      timings: false,
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities.web(keyboard: false),
        ),
      ],
    );
    expect(find.text('Streaming'), findsOneWidget);
    expect(find.text('Open Downloads'), findsNothing);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(h.audio.calls, ['playQueue']);
  });

  testWidgets('a surah the reciter has nowhere gets a calm prompt', (
    tester,
  ) async {
    final h = await _pump(tester, [
      quranTrack(2, artist: 'Library Reciter', downloaded: false),
    ]);
    expect(
      find.text("Al-Faatiha by Library Reciter isn't downloaded yet."),
      findsOneWidget,
    );
    expect(find.text('Open Downloads'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    expect(h.audio.calls, isEmpty, reason: 'nothing to play, nothing fetched');
  });

  testWidgets('play starts the open surah through the player', (tester) async {
    final h = await _pump(tester, [quranTrack(1)]);
    expect(find.text('Open Downloads'), findsNothing);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(h.audio.calls, ['playQueue']);
  });

  testWidgets('the recited ayah is marked and a tap seeks to another', (
    tester,
  ) async {
    final h = await _pump(tester, [quranTrack(1)]);
    h.queue.add(QueueState(queue: [h.tracks.first]));
    h.playback.add(PlaybackState(playing: true));
    h.position.add(const Duration(seconds: 11));
    await _settle(tester);

    expect(_tile(tester, 3).isReciting, isTrue);
    expect(_tile(tester, 2).isReciting, isFalse);
    expect(find.textContaining('Reciting ayah 3'), findsOneWidget);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.text('Ayah 5'));
    await tester.pump();
    expect(h.audio.seekedTo, const Duration(seconds: 20));
  });

  testWidgets('without the recitation loaded a tap does not seek', (
    tester,
  ) async {
    final h = await _pump(tester, [quranTrack(1)]);
    expect(_tile(tester, 5).onTap, isNull);
    await tester.tap(find.text('Ayah 5'));
    expect(h.audio.calls, isEmpty);
  });

  testWidgets('missing timings can be fetched on request', (tester) async {
    await _pump(tester, [quranTrack(1)], timings: false);
    expect(find.text('Get timings'), findsOneWidget);
  });

  testWidgets('the default reciter is chosen in Settings', (tester) async {
    final h = await _pump(tester, [
      quranTrack(1, artist: 'zaid', downloaded: false),
    ], child: const DefaultReciterTile());
    await tester.tap(find.text('Choose for me'));
    await _settle(tester);
    await tester.tap(find.text('zaid').last);
    await _settle(tester);
    expect(h.settings.writes, [(DefaultReciterNotifier.settingsKey, 'zaid')]);
  });

  testWidgets('the header repeats the recited ayah and shows the loop', (
    tester,
  ) async {
    final h = await _pump(tester, [quranTrack(1)]);
    final rec = h.container.read(surahRecitationProvider).value!;
    h.queue.add(QueueState(queue: rec.queue, currentIndex: rec.index));
    h.playback.add(PlaybackState(playing: true));
    h.position.add(const Duration(seconds: 11));
    await _settle(tester);

    await tester.tap(find.byTooltip('Repeat for memorising'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repeat ayah 3  ×5'));
    await _settle(tester);
    expect(h.audio.seekedTo, const Duration(seconds: 10));
    expect(find.text('Ayah 3 · 1/5'), findsOneWidget);

    await tester.tap(find.byTooltip('Stop repeating'));
    await _settle(tester);
    expect(h.container.read(hifzControllerProvider), isNull);
    expect(find.byTooltip('Repeat for memorising'), findsOneWidget);
  });

  testWidgets('a range is picked in a dialog', (tester) async {
    final h = await _pump(tester, [quranTrack(1)]);
    await tester.tap(find.byTooltip('Repeat for memorising'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repeat a range…'));
    await tester.pumpAndSettle();
    expect(find.text('Repeat a range'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await _settle(tester);
    final loop = h.container.read(hifzControllerProvider);
    expect((loop?.from, loop?.to, loop?.times), (1, 1, 3));
    expect(h.audio.calls.first, 'playQueue', reason: 'not loaded: starts it');
  });
}
