// Recitation in the reader: finding the audio, choosing the reciter, the
// ayah being recited, and what the controls do.
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/downloads/data/download_repository.dart';
import 'package:deen_audio/features/downloads/data/download_service.dart';
import 'package:deen_audio/features/downloads/data/timings_fetcher.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/recitation/data/recitation_finder.dart';
import 'package:deen_audio/features/recitation/data/timings_repository.dart';
import 'package:deen_audio/features/recitation/providers/recitation_controller.dart';
import 'package:deen_audio/features/recitation/providers/recitation_notice.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:deen_audio/features/recitation/providers/reciter_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_download_server.dart';
import 'support/memory_file_store.dart';
import 'support/qdc_fixture.dart';
import 'support/recitation_harness.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('finder', () {
    test('offers catalog reciters and Library artists, sorted', () {
      final names = reciterNames([
        quranTrack(1, artist: 'zaid', downloaded: false),
        quranTrack(2, artist: 'Test Reciter'),
      ], timedFixtureCatalog());
      expect(names, ['Test Reciter', 'zaid']);
    });

    test('queues the reciter\'s surahs in order, starting at this one', () {
      final rec = findRecitation(
        tracks: [quranTrack(112), quranTrack(1), quranTrack(2)],
        catalog: timedFixtureCatalog(),
        reciter: 'Test Reciter',
        surah: 2,
      );
      expect(rec.queue.map((t) => t.surahNumber), ['1', '2', '112']);
      expect(rec.index, 1);
      expect(rec.track!.surahNumber, '2');
    });

    test('a download carries its timings path and catalog file', () {
      final rec = findRecitation(
        tracks: [quranTrack(1)],
        catalog: timedFixtureCatalog(),
        reciter: 'Test Reciter',
        surah: 1,
      );
      expect(rec.timingsPath, fatihaTimingsPath);
      expect(rec.catalogFileId, 'test-reciter-001');
      expect(rec.offersTimings, isTrue);
    });

    test('prefers a download over a scanned file of the same surah', () {
      final rec = findRecitation(
        tracks: [quranTrack(1, downloaded: false), quranTrack(1)],
        catalog: timedFixtureCatalog(),
        reciter: 'Test Reciter',
        surah: 1,
      );
      expect(rec.queue, hasLength(1));
      expect(rec.track!.trackKey, 'dl:test-reciter-001');
    });

    test('a scanned file plays without timings', () {
      final rec = findRecitation(
        tracks: [quranTrack(1, artist: 'Folder', downloaded: false)],
        catalog: timedFixtureCatalog(),
        reciter: 'Folder',
        surah: 1,
      );
      expect(rec.isAvailable, isTrue);
      expect(rec.timingsPath, isNull);
      expect(rec.catalogFileId, isNull);
    });

    test('a surah neither here nor in the catalog is not available', () {
      final rec = findRecitation(
        tracks: [quranTrack(2, artist: 'Library Reciter', downloaded: false)],
        catalog: timedFixtureCatalog(),
        reciter: 'Library Reciter',
        surah: 1,
      );
      expect(rec.isAvailable, isFalse);
      expect(rec.track, isNull);
      expect(rec.streaming, isFalse);
    });
  });

  group('reciter choice', () {
    late RecitationHarness h;
    tearDown(() => h.dispose());

    Future<String?> active() async {
      await h.ready();
      return h.container.read(activeReciterProvider);
    }

    test('falls back to a reciter who has the open surah', () async {
      h = RecitationHarness([quranTrack(1, artist: 'zaid', downloaded: false)]);
      expect(await active(), 'zaid');
    });

    test('the default from Settings wins, the session pick over it', () async {
      h = RecitationHarness([quranTrack(1, artist: 'zaid', downloaded: false)]);
      await h.container
          .read(defaultReciterProvider.notifier)
          .set('Test Reciter');
      expect(await active(), 'Test Reciter');
      expect(
        h.settings.values[DefaultReciterNotifier.settingsKey],
        'Test Reciter',
      );
      h.container.read(readerReciterProvider.notifier).state = 'zaid';
      expect(await active(), 'zaid');
    });

    test('a saved default is restored', () async {
      h = RecitationHarness([]);
      h.settings.values[DefaultReciterNotifier.settingsKey] = 'Test Reciter';
      await h.container.read(defaultReciterProvider.notifier).loaded;
      expect(h.container.read(defaultReciterProvider), 'Test Reciter');
    });
  });

  group('playback', () {
    late RecitationHarness h;
    setUp(() async {
      h = RecitationHarness([quranTrack(1), quranTrack(2)]);
      h.container.listen(recitingAyahProvider, (_, __) {});
      await h.ready();
      await h.saveTimings(fatihaTimings());
      await h.settle();
    });
    tearDown(() => h.dispose());

    Future<void> loadFatiha({bool playing = true}) async {
      final rec = h.container.read(surahRecitationProvider).value!;
      h.queue.add(QueueState(queue: rec.queue, currentIndex: rec.index));
      h.playback.add(PlaybackState(playing: playing));
      await h.settle();
    }

    test('loads the saved timings of the open surah', () async {
      final t = await h.container.read(surahTimingsProvider.future);
      expect(t!.spans, hasLength(7));
    });

    test('play queues the reciter from the open surah', () async {
      await h.container.read(recitationControllerProvider).togglePlay();
      expect(h.audio.calls, ['playQueue']);
      expect(h.audio.queue!.map((t) => t.surahNumber), ['1', '2']);
      expect(h.audio.startIndex, 0);
    });

    test('pauses and resumes when this surah is already loaded', () async {
      await loadFatiha();
      final controller = h.container.read(recitationControllerProvider);
      await controller.togglePlay();
      h.playback.add(PlaybackState(playing: false));
      await h.settle();
      await controller.togglePlay();
      expect(h.audio.calls, ['pause', 'resume']);
    });

    test('the reciting ayah follows the position', () async {
      await h.container.read(surahTimingsProvider.future);
      expect(h.container.read(recitingAyahProvider), isNull);
      await loadFatiha();
      h.position.add(const Duration(seconds: 11));
      await h.settle();
      expect(h.container.read(recitingAyahProvider), 3);
    });

    test('tapping an ayah seeks to its start only while loaded', () async {
      await h.container.read(surahTimingsProvider.future);
      final controller = h.container.read(recitationControllerProvider);
      await controller.seekToAyah(4);
      expect(h.audio.calls, isEmpty);
      await loadFatiha(playing: false);
      await controller.seekToAyah(4);
      expect(h.audio.seekedTo, const Duration(seconds: 15));
    });

    test('the reader follows playback into the next surah', () async {
      h.container.read(recitationFollowProvider);
      final rec = h.container.read(surahRecitationProvider).value!;
      h.queue.add(QueueState(queue: rec.queue, currentIndex: 0));
      await h.settle();
      h.queue.add(QueueState(queue: rec.queue, currentIndex: 1));
      await h.settle();
      expect(h.container.read(selectedSurahNumberProvider), 2);
    });

    test('but not when the reader is on another surah', () async {
      h.container.read(recitationFollowProvider);
      final rec = h.container.read(surahRecitationProvider).value!;
      h.queue.add(QueueState(queue: rec.queue, currentIndex: 0));
      await h.settle();
      h.container.read(selectedSurahNumberProvider.notifier).state = 36;
      h.queue.add(QueueState(queue: rec.queue, currentIndex: 1));
      await h.settle();
      expect(h.container.read(selectedSurahNumberProvider), 36);
    });
  });

  test('getting missing timings fetches and loads them', () async {
    final db = testDatabase();
    final server = FakeDownloadServer({
      '/timings/001.json': utf8.encode(
        qdcBody(audio: 'https://example.com/audio/001.mp3'),
      ),
    });
    late RecitationHarness h;
    h = RecitationHarness(
      [quranTrack(1)],
      extra: [
        downloadServiceProvider.overrideWith(
          (ref) async => DownloadService(
            client: server.client,
            files: h.files,
            repo: DownloadRepository(db),
            catalog: timedFixtureCatalog(),
            timings: TimingsFetcher(client: server.client, files: h.files),
          ),
        ),
      ],
    );
    addTearDown(() async {
      h.dispose();
      await db.close();
    });
    final audio = await h.files.openAppend('audio/test-reciter/001.mp3');
    audio.add(List.filled(8, 1)); // the fixture's catalog size
    await audio.close();
    await h.ready();
    expect(await h.container.read(surahTimingsProvider.future), isNull);

    await h.container.read(recitationControllerProvider).fetchMissingTimings();
    expect(
      h.container.read(timingsFetchProvider('test-reciter-001'))?.value,
      TimingsResult.saved,
    );
    final t = await h.container.read(surahTimingsProvider.future);
    expect(t!.spans.map((s) => s.ayah), [1, 2, 3]);
  });

  group('notice', () {
    Future<RecitationNotice?> noticeFor(
      List<Track> tracks, {
      bool timings = false,
      AsyncValue<TimingsResult>? fetch,
    }) async {
      final h = RecitationHarness(tracks);
      addTearDown(h.dispose);
      if (timings) await h.saveTimings(fatihaTimings());
      await h.ready();
      if (fetch != null) {
        h.container
                .read(timingsFetchProvider('test-reciter-001').notifier)
                .state =
            fetch;
      }
      await h.container.read(surahTimingsProvider.future);
      return h.container.read(recitationNoticeProvider);
    }

    test('says what is missing, and nothing when all is there', () async {
      expect(
        await noticeFor([
          quranTrack(2, artist: 'Library Reciter', downloaded: false),
        ]),
        RecitationNotice.notDownloaded,
      );
      expect(await noticeFor([quranTrack(2)]), RecitationNotice.streaming);
      expect(
        await noticeFor([
          quranTrack(2),
        ], fetch: const AsyncData(TimingsResult.failed)),
        RecitationNotice.timingsFailed,
        reason: 'streaming, and its timings could not be fetched',
      );
      expect(
        await noticeFor([
          quranTrack(1, artist: 'Test Reciter', downloaded: false),
        ]),
        RecitationNotice.scannedOnly,
      );
      expect(await noticeFor([quranTrack(1)]), RecitationNotice.timingsMissing);
      expect(
        await noticeFor([
          quranTrack(1),
        ], fetch: const AsyncData(TimingsResult.audioMismatch)),
        RecitationNotice.olderRecording,
      );
      expect(
        await noticeFor([
          quranTrack(1),
        ], fetch: const AsyncData(TimingsResult.failed)),
        RecitationNotice.timingsFailed,
      );
      expect(await noticeFor([quranTrack(1)], timings: true), isNull);
    });
  });

  group('TimingsRepository', () {
    test('a damaged or mismatched file reads as no timings', () async {
      final files = MemoryFileStore();
      final repo = TimingsRepository(files);
      expect(await repo.load('a.json', surah: 1), isNull);
      final sink = await files.openAppend('a.json');
      sink.add('{"format": "x"}'.codeUnits);
      await sink.close();
      expect(await repo.load('a.json', surah: 1), isNull);
      await files.delete('a.json');
      final ok = await files.openAppend('a.json');
      ok.add(fatihaTimings().encode().codeUnits);
      await ok.close();
      expect(await repo.load('a.json', surah: 2), isNull);
      expect(await repo.load('a.json', surah: 1), isNotNull);
    });
  });
}
