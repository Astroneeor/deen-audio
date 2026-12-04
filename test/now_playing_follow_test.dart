// Follow-along in now playing belongs to the track that is playing (its
// reciter and surah), not to the surah the Quran reader happens to show.
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/ayah.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/features/downloads/providers/download_providers.dart';
import 'package:deen_audio/features/now_playing/providers/now_playing_providers.dart';
import 'package:deen_audio/features/quran/providers/quran_providers.dart';
import 'package:deen_audio/features/recitation/data/recitation_finder.dart';
import 'package:deen_audio/features/recitation/providers/playing_recitation_providers.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_download_server.dart';
import 'support/qdc_fixture.dart';
import 'support/recitation_harness.dart';

const _fatihaUrl = 'https://example.com/audio/001.mp3';

Surah _surah(int n) => Surah()
  ..number = n
  ..name = 'سورة'
  ..englishName = 'Surah $n'
  ..englishNameTranslation = 'Surah $n'
  ..numberOfAyahs = 7
  ..revelationType = 'Meccan';

List<Ayah> _ayahs(int surah) => [
  for (var i = 1; i <= 7; i++)
    Ayah()
      ..surahNumber = surah
      ..ayahNumber = i
      ..arabicText = 'ayah-$surah-$i'
      ..translation = 'meaning-$surah-$i',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RecitationHarness h;
  late FakeDownloadServer server;

  /// The reader shows [readerSurah]; nothing but now playing is listened to.
  Future<void> open({
    required int readerSurah,
    bool cached = false,
    List<int> downloaded = const [],
  }) async {
    server = FakeDownloadServer({
      '/timings/001.json': utf8.encode(qdcBody(audio: _fatihaUrl)),
    });
    h = RecitationHarness(
      [for (final n in downloaded) quranTrack(n)],
      extra: [
        downloadHttpClientProvider.overrideWithValue(server.client),
        currentTrackProvider.overrideWith((ref) => Stream.value(null)),
        surahsProvider.overrideWith((ref) => [_surah(1), _surah(2)]),
        selectedSurahNumberProvider.overrideWith((ref) => readerSurah),
        currentAyahsProvider.overrideWith((ref) => _ayahs(readerSurah)),
        playingAyahsProvider.overrideWith(
          (ref) => _ayahs(ref.watch(playingRecitationProvider)!.surahNumber),
        ),
      ],
    );
    addTearDown(h.dispose);
    if (cached) await h.saveTimings(fatihaTimings());
    await h.ready();
    h.container.listen(nowPlayingProvider, (_, __) {});
  }

  /// As after a reload: the session is put back paused on Al-Faatiha.
  Future<void> restored({bool playing = false, Duration? at}) async {
    final rec = findRecitation(
      tracks: h.tracks,
      catalog: timedFixtureCatalog(),
      reciter: 'Test Reciter',
      surah: 1,
    );
    h.queue.add(QueueState(queue: rec.queue, currentIndex: rec.index));
    h.playback.add(PlaybackState(playing: playing));
    for (var i = 0; i < 8; i++) {
      await h.settle();
    }
    if (at != null) h.position.add(at);
    await h.settle();
  }

  test('with the reader on another surah, the playing surah is followed '
      'from its cached timings', () async {
    await open(readerSurah: 2, cached: true);
    await restored(at: const Duration(seconds: 11));
    expect(h.container.read(recitingAyahProvider), isNull);
    expect(h.container.read(playingAyahProvider), 3);
    final follow = h.container.read(nowPlayingProvider)!.follow!;
    expect(follow.current.arabicText, 'ayah-1-3');
    expect(follow.previous?.ayahNumber, 2);
    expect(follow.next?.ayahNumber, 4);
    expect(server.requests, isEmpty, reason: 'the cache was enough');

    h.position.add(const Duration(seconds: 21));
    await h.settle();
    expect(h.container.read(nowPlayingProvider)!.follow!.current.ayahNumber, 5);
  });

  test('a stream resumed with the reader elsewhere has its timings '
      'fetched', () async {
    await open(readerSurah: 2);
    await restored(playing: true, at: const Duration(seconds: 7));
    expect(server.requests.map((r) => r.url.path), ['/timings/001.json']);
    await h.container.read(playingTimingsProvider.future);
    await h.settle();
    expect(h.container.read(playingAyahProvider), 2);
    expect(await h.files.exists(fatihaTimingsPath), isTrue);
  });

  test('a downloaded surah is followed the same way', () async {
    await open(readerSurah: 2, cached: true, downloaded: [1, 2]);
    await restored(at: const Duration(seconds: 6));
    expect(h.container.read(playingRecitationProvider)!.streaming, isFalse);
    expect(h.container.read(nowPlayingProvider)!.follow!.current.ayahNumber, 2);
  });

  test('a scanned file of a surah that also has a download is not followed '
      "with the download's timings", () async {
    await open(readerSurah: 2, cached: true, downloaded: [1]);
    final scanned = quranTrack(1, downloaded: false);
    h.queue.add(QueueState(queue: [scanned]));
    for (var i = 0; i < 8; i++) {
      await h.settle();
    }
    h.position.add(const Duration(seconds: 6));
    await h.settle();
    expect(h.container.read(playingRecitationProvider), isNull);
    expect(h.container.read(nowPlayingProvider)!.follow, isNull);
  });

  test(
    'when the queue moves on, the old surah is no longer followed',
    () async {
      await open(readerSurah: 2, cached: true);
      await restored(at: const Duration(seconds: 11));
      final q = findRecitation(
        tracks: const [],
        catalog: timedFixtureCatalog(),
        reciter: 'Test Reciter',
        surah: 112,
      );
      h.queue.add(QueueState(queue: q.queue, currentIndex: q.index));
      for (var i = 0; i < 8; i++) {
        await h.settle();
      }
      expect(h.container.read(playingAyahProvider), isNull);
      expect(h.container.read(nowPlayingProvider)!.follow, isNull);
    },
  );
}
