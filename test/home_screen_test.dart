import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/app/router.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/adhkar/data/adhkar_repository.dart';
import 'package:deen_audio/features/adhkar/providers/adhkar_providers.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/home/ui/home_screen.dart';
import 'package:deen_audio/features/library/providers/library_providers.dart';
import 'package:deen_audio/features/prayer/providers/prayer_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_search_providers.dart';
import 'package:deen_audio/features/updates/providers/update_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support/empty_settings_repository.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';

class _Svc implements AudioPlayerService {
  final calls = <String>[];

  @override
  Duration resumePosition = Duration.zero;

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async =>
      calls.add('${tracks.map((t) => t.title).join(',')} @$startIndex');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _now = DateTime(2026, 12, 1, 18, 30); // evening, no location set

Track _t(int i, String artist, {int? playedMinutesAgo}) => Track()
  ..id = i
  ..title = 'Surah $i'
  ..artist = artist
  ..type = TrackType.quran
  ..surahNumber = '$i'
  ..trackKey = 'dl:$artist-$i'
  ..lastPlayed = playedMinutesAgo == null
      ? null
      : _now.toUtc().subtract(Duration(minutes: playedMinutesAgo))
  ..filePath = '/m/$artist/$i.mp3';

Surah _surah(int n, String en) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = en
  ..englishNameTranslation = en
  ..numberOfAyahs = 110
  ..revelationType = 'Meccan';

Future<(ProviderContainer, _Svc, GoRouter)> _pump(
  WidgetTester tester, {
  List<Track>? tracks,
  Track? session,
  Duration sessionAt = Duration.zero,
  bool playing = false,
}) async {
  tester.view.physicalSize = const Size(1100, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final svc = _Svc()..resumePosition = sessionAt;
  final container = ProviderContainer(
    overrides: [
      audioPlayerServiceProvider.overrideWithValue(svc),
      catalogProvider.overrideWith((ref) async => Catalog(const [])),
      updateCheckerProvider.overrideWithValue(null),
      currentTrackProvider.overrideWith(
        (ref) => Stream<MediaItem?>.value(null),
      ),
      queueStateProvider.overrideWith(
        (ref) => Stream.value(QueueState(queue: [?session])),
      ),
      playbackStateProvider.overrideWith(
        (ref) => Stream.value(PlaybackState(playing: playing)),
      ),
      settingsRepositoryProvider.overrideWithValue(EmptySettingsRepository()),
      clockProvider.overrideWithValue(() => _now),
      tracksStreamProvider.overrideWith(
        (ref) => Stream.value(
          tracks ??
              [
                _t(1, 'A', playedMinutesAgo: 300),
                _t(2, 'A', playedMinutesAgo: 30),
                _t(3, 'A'),
                _t(2, 'B'),
              ],
        ),
      ),
      lastReadProvider.overrideWith((ref) async => (surah: 18, ayah: 23)),
      surahsProvider.overrideWith((ref) => [_surah(18, 'Al-Kahf')]),
      hisnBookProvider.overrideWith(
        (ref) => const HisnBook([
          AdhkarChapter(id: 1, title: 'Waking', items: []),
          AdhkarChapter(
            id: HisnBook.morningEveningId,
            title: 'Morning and evening',
            items: [
              Dhikr(id: 1, arabic: 'a', count: 1),
              Dhikr(id: 2, arabic: 'b', count: 3),
            ],
          ),
        ]),
      ),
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
      for (final r in [AppRoutes.quran, AppRoutes.adhkar, AppRoutes.library])
        GoRoute(path: r, builder: (_, __) => Text('page $r')),
    ],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (container, svc, router);
}

void main() {
  testWidgets('continue listening plays on through the same reciter', (
    tester,
  ) async {
    final (_, svc, _) = await _pump(tester);
    await tester.tap(find.text('Play'));
    // Album of reciter A in Library order, starting at the last played.
    expect(svc.calls, ['Surah 1,Surah 2,Surah 3 @1']);
  });

  testWidgets('continue reading opens the last-read ayah in the reader', (
    tester,
  ) async {
    final (c, _, _) = await _pump(tester);
    expect(find.text('Al-Kahf'), findsOneWidget);
    expect(find.text('Ayah 23 of 110'), findsOneWidget);
    await tester.tap(find.text('Open the reader'));
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRoutes.quran}'), findsOneWidget);
    expect(c.read(selectedSurahNumberProvider), 18);
    final req = c.read(ayahFocusRequestProvider)!;
    expect((req.surahNumber, req.ayahNumber, req.highlight), (18, 23, false));
  });

  testWidgets("today's adhkar follows the time of day", (tester) async {
    final (c, _, _) = await _pump(tester);
    expect(find.text('Evening adhkar'), findsOneWidget);
    expect(find.textContaining('2 adhkar'), findsOneWidget);
    c.read(selectedChapterIdProvider.notifier).state = 1;
    await tester.tap(find.text('Begin'));
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRoutes.adhkar}'), findsOneWidget);
    // Morning and evening share Hisn al-Muslim's chapter 27.
    expect(c.read(selectedChapterIdProvider), HisnBook.morningEveningId);
  });

  testWidgets('with nothing played and no reciter to offer, Home points to '
      'the Library, with no empty section below', (tester) async {
    await _pump(tester, tracks: const []);
    expect(find.text('Nothing played yet'), findsOneWidget);
    expect(find.text('Recently played'), findsNothing);
    expect(find.text('What you play shows up here.'), findsNothing);
    await tester.tap(find.text('Open Library'));
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRoutes.library}'), findsOneWidget);
  });

  testWidgets('with audio on this device but nothing played, Listen now '
      'starts that reciter at Al-Faatiha', (tester) async {
    final (_, svc, _) = await _pump(
      tester,
      tracks: [_t(2, 'A'), _t(1, 'A'), _t(1, 'B')],
    );
    expect(find.text('Al-Faatiha'), findsOneWidget);
    await tester.tap(find.text('Listen now'));
    expect(svc.calls, ['Surah 1,Surah 2 @0']);
  });

  // A surah streamed from the catalog is not a Library track: it has no
  // play history there. What was last played is the session the player
  // holds (put back at launch), and Home continues that.
  Track streamed() => _t(36, 'Catalog Reciter')
    ..title = '36. Yaseen'
    ..filePath = 'https://example.com/audio/036.mp3';

  testWidgets('a streamed surah put back at launch is continued where it '
      'was, not replaced by "Listen now"', (tester) async {
    final (_, svc, _) = await _pump(
      tester,
      tracks: const [],
      session: streamed(),
      sessionAt: const Duration(minutes: 2, seconds: 15),
    );
    expect(find.text('CONTINUE LISTENING'), findsOneWidget);
    expect(find.text('36. Yaseen'), findsOneWidget);
    expect(find.text('Catalog Reciter · at 02:15'), findsOneWidget);
    expect(find.text('Listen now'), findsNothing);
    expect(find.text('START LISTENING'), findsNothing);
    await tester.tap(find.text('Resume'));
    expect(svc.calls, ['resume'], reason: 'the queue is not replaced');
  });

  testWidgets('the session wins over an older Library play, and resumes '
      'rather than restarting its album', (tester) async {
    final (_, svc, _) = await _pump(tester, session: streamed());
    expect(find.text('Catalog Reciter'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    expect(svc.calls, ['resume']);
  });

  testWidgets('while it plays the card says so and pauses', (tester) async {
    final (_, svc, _) = await _pump(
      tester,
      tracks: const [],
      session: streamed(),
      sessionAt: const Duration(seconds: 40),
      playing: true,
    );
    expect(find.text('NOW PLAYING'), findsOneWidget);
    expect(find.text('Catalog Reciter'), findsOneWidget);
    await tester.tap(find.text('Pause'));
    expect(svc.calls, ['pause']);
  });
}
