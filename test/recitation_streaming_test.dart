// A surah that is not on this device plays by streaming the catalog's
// recording, follows along with timings fetched for it, and carries on
// through the reciter's surahs.
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/features/downloads/data/timings_fetcher.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/now_playing/providers/now_playing_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/recitation/data/recitation_finder.dart';
import 'package:deen_audio/features/recitation/providers/recitation_controller.dart';
import 'package:deen_audio/features/recitation/providers/recitation_notice.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:deen_audio/features/recitation/providers/reciter_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_download_server.dart';
import 'support/memory_file_store.dart';
import 'support/qdc_fixture.dart';
import 'support/recitation_harness.dart';

const _fatihaUrl = 'https://example.com/audio/001.mp3';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('what plays', () {
    SurahRecitation find(List<int> downloaded, int surah, {int? scanned}) =>
        findRecitation(
          tracks: [
            for (final n in downloaded) quranTrack(n),
            if (scanned != null) quranTrack(scanned, downloaded: false),
          ],
          catalog: timedFixtureCatalog(),
          reciter: 'Test Reciter',
          surah: surah,
        );

    test('nothing downloaded: the catalog recording is streamed', () {
      final rec = find([], 1);
      expect(rec.isAvailable, isTrue);
      expect(rec.streaming, isTrue);
      expect(rec.track!.filePath, _fatihaUrl);
      expect(rec.track!.title, '1. Al-Faatiha');
      expect(rec.track!.artist, 'Test Reciter');
      expect(rec.track!.surahNumber, '1');
    });

    test('a stream is keyed like its download, and can have timings', () {
      final rec = find([], 1);
      expect(rec.track!.trackKey, 'dl:test-reciter-001');
      expect(rec.catalogFileId, 'test-reciter-001');
      expect(rec.offersTimings, isTrue);
      expect(rec.timingsPath, fatihaTimingsPath);
    });

    test('its queue carries on through every surah of the reciter', () {
      final rec = find([], 112);
      expect(rec.queue.map((t) => t.surahNumber), [
        '1',
        '2',
        '112',
        '113',
        '114',
      ]);
      expect(rec.index, 2);
      expect(rec.queue.every((t) => t.filePath.startsWith('https://')), isTrue);
    });

    test('in that queue a surah on this device plays from the device', () {
      final rec = find([2], 112, scanned: 113);
      expect(rec.streaming, isTrue);
      expect(rec.queue.map((t) => t.filePath), [
        _fatihaUrl,
        '/store/audio/test-reciter/002.mp3',
        'https://example.com/audio/112.mp3',
        '/music/Test Reciter/113.mp3',
        'https://example.com/audio/114.mp3',
      ]);
    });

    test('a surah on this device is preferred, with a queue that needs no '
        'network', () {
      final rec = find([1, 2], 1);
      expect(rec.streaming, isFalse);
      expect(rec.queue.map((t) => t.filePath), [
        '/store/audio/test-reciter/001.mp3',
        '/store/audio/test-reciter/002.mp3',
      ]);
    });

    test('a reciter who is only in the Library has nothing to stream', () {
      final rec = findRecitation(
        tracks: [quranTrack(2, artist: 'Library Reciter', downloaded: false)],
        catalog: timedFixtureCatalog(),
        reciter: 'Library Reciter',
        surah: 1,
      );
      expect(rec.isAvailable, isFalse);
      expect(
        streamableSurahs(timedFixtureCatalog(), 'Library Reciter'),
        isEmpty,
      );
      expect(streamableSurahs(timedFixtureCatalog(), 'Test Reciter'), {
        1,
        2,
        112,
        113,
        114,
      });
      expect(streamableSurahs(null, 'Test Reciter'), isEmpty);
    });
  });

  group('in the reader', () {
    late RecitationHarness h;
    late FakeDownloadServer server;

    Future<void> open({bool cached = false}) async {
      server = FakeDownloadServer({
        '/timings/001.json': utf8.encode(qdcBody(audio: _fatihaUrl)),
      });
      h = RecitationHarness(
        [],
        extra: [downloadHttpClientProvider.overrideWithValue(server.client)],
      );
      if (cached) await h.saveTimings(fatihaTimings());
      await h.ready();
      h.container.listen(recitationFollowProvider, (_, __) {});
      h.container.listen(recitingAyahProvider, (_, __) {});
      h.container.listen(recitationNoticeProvider, (_, __) {});
      await h.container.read(surahTimingsProvider.future);
    }

    /// The player reports the open surah's stream as its current track.
    Future<void> nowLoaded({int? index}) async {
      final rec = h.container.read(surahRecitationProvider).value!;
      h.queue.add(
        QueueState(queue: rec.queue, currentIndex: index ?? rec.index),
      );
      h.playback.add(PlaybackState(playing: true));
      for (var i = 0; i < 6; i++) {
        await h.settle();
      }
    }

    tearDown(() => h.dispose());

    test('play streams at once; nothing is fetched before it', () async {
      await open();
      expect(
        h.container.read(recitationNoticeProvider),
        RecitationNotice.streaming,
      );
      expect(server.requests, isEmpty);
      await h.container.read(recitationControllerProvider).togglePlay();
      expect(h.audio.calls, ['playQueue']);
      expect(h.audio.queue![h.audio.startIndex!].filePath, _fatihaUrl);
      expect(h.audio.queue, hasLength(5));
    });

    test('follow-along works: timings are fetched once it plays', () async {
      await open();
      await nowLoaded();
      expect(server.requests.map((r) => r.url.path), ['/timings/001.json']);
      final timings = await h.container.read(surahTimingsProvider.future);
      expect(timings!.spans.map((s) => s.ayah), [1, 2, 3]);

      h.position.add(const Duration(seconds: 7));
      await h.settle();
      expect(h.container.read(recitingAyahProvider), 2);
      h.position.add(const Duration(seconds: 12));
      await h.settle();
      expect(h.container.read(recitingAyahProvider), 3);
      expect(
        h.container.read(recitationNoticeProvider),
        RecitationNotice.streaming,
      );
    });

    test('"Listen now" from Home: now playing follows along although the '
        'reader was never opened', () async {
      server = FakeDownloadServer({
        '/timings/001.json': utf8.encode(qdcBody(audio: _fatihaUrl)),
      });
      h = RecitationHarness(
        [],
        extra: [
          downloadHttpClientProvider.overrideWithValue(server.client),
          currentTrackProvider.overrideWith((ref) => Stream.value(null)),
          surahsProvider.overrideWith((ref) => []),
          currentAyahsProvider.overrideWith((ref) => []),
        ],
      );
      await h.ready();
      // Only the now-playing view is on screen: no Quran screen, no reader.
      h.container.listen(nowPlayingProvider, (_, __) {});
      h.container.listen(recitingAyahProvider, (_, __) {});
      await h.container.read(surahTimingsProvider.future);
      await nowLoaded();
      expect(server.requests.map((r) => r.url.path), ['/timings/001.json']);
      await h.container.read(surahTimingsProvider.future);
      h.position.add(const Duration(seconds: 7));
      await h.settle();
      expect(h.container.read(recitingAyahProvider), 2);
    });

    test('the timings are cached where the download would keep them', () async {
      await open();
      await nowLoaded();
      await h.container.read(surahTimingsProvider.future);
      expect(await h.files.exists(fatihaTimingsPath), isTrue);
      expect(
        await h.files.exists('audio/test-reciter/001.mp3'),
        isFalse,
        reason: 'the audio itself is not saved',
      );
    });

    test('cached timings are used without asking again', () async {
      await open(cached: true);
      await nowLoaded();
      expect(server.requests, isEmpty);
      h.position.add(const Duration(seconds: 11));
      await h.settle();
      expect(h.container.read(recitingAyahProvider), 3);
    });

    test('offline: it still plays, and timings can be tried again', () async {
      await open();
      server.connectError = Exception('offline');
      await nowLoaded();
      expect(
        h.container.read(recitationNoticeProvider),
        RecitationNotice.timingsFailed,
      );
      expect(
        server.requests,
        hasLength(1),
        reason: 'asked once, not in a loop',
      );

      server.connectError = null;
      await h.container
          .read(recitationControllerProvider)
          .fetchMissingTimings();
      expect(await h.container.read(surahTimingsProvider.future), isNotNull);
      expect(
        h.container.read(recitationNoticeProvider),
        RecitationNotice.streaming,
      );
    });

    test('the reader follows the stream into the next surah', () async {
      await open();
      await nowLoaded();
      await nowLoaded(index: 1);
      expect(h.container.read(selectedSurahNumberProvider), 2);
      final rec = h.container.read(surahRecitationProvider).value!;
      expect(rec.streaming, isTrue);
      expect(rec.track!.filePath, 'https://example.com/audio/002.mp3');
      expect(h.container.read(recitationPlaybackProvider).loaded, isTrue);
    });

    test('the picker can tell streaming from not available', () async {
      await open();
      expect(
        h.container.read(reciterAvailabilityProvider)['Test Reciter'],
        <int>{},
      );
      expect(
        h.container.read(reciterStreamableProvider)['Test Reciter'],
        contains(1),
      );
    });
  });

  group('timings for a stream', () {
    late MemoryFileStore files;
    late FakeDownloadServer server;
    late TimingsFetcher fetcher;
    final file = timedFixtureCatalog().file('test-reciter-001')!;
    const audioPath = 'audio/test-reciter/001.mp3';

    setUp(() {
      files = MemoryFileStore();
      server = FakeDownloadServer({
        '/timings/001.json': utf8.encode(qdcBody(audio: _fatihaUrl)),
      });
      fetcher = TimingsFetcher(client: server.client, files: files);
    });

    test('are saved without the audio being on disk', () async {
      expect(
        await fetcher.fetch(file, audioPath, streamed: true),
        TimingsResult.saved,
      );
      expect(await files.exists(TimingsFetcher.pathFor(audioPath)), isTrue);
      expect(
        await fetcher.fetch(file, audioPath, streamed: true),
        TimingsResult.present,
      );
      expect(server.requests, hasLength(1));
    });

    test(
      'a download still needs its audio to be the catalog recording',
      () async {
        expect(
          await fetcher.fetch(file, audioPath),
          TimingsResult.audioMismatch,
        );
        expect(server.requests, isEmpty);
      },
    );
  });
}
