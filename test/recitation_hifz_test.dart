// Hifz repeat: one ayah N times, or a range of ayahs, by seeking within the
// full-surah recording with follow-along's ayah timings.
import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/features/recitation/providers/hifz_controller.dart';
import 'package:deen_audio/features/recitation/providers/recitation_providers.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recitation_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RecitationHarness h;

  /// Al-Faatiha loaded and playing, with timings (ayah n: (n-1)*5 s – n*5 s).
  Future<HifzController> ready({bool loaded = true}) async {
    h = RecitationHarness([quranTrack(1), quranTrack(2)]);
    await h.ready();
    await h.saveTimings(fatihaTimings());
    h.container.listen(hifzControllerProvider, (_, __) {});
    h.container.listen(recitationPlaybackProvider, (_, __) {});
    await h.container.read(surahTimingsProvider.future);
    if (loaded) {
      final rec = h.container.read(surahRecitationProvider).value!;
      h.queue.add(QueueState(queue: rec.queue, currentIndex: rec.index));
      h.playback.add(PlaybackState(playing: true));
      await h.settle();
    }
    return h.container.read(hifzControllerProvider.notifier);
  }

  tearDown(() => h.dispose());

  Future<void> at(int ms) async {
    h.position.add(Duration(milliseconds: ms));
    await h.settle();
  }

  test('repeats one ayah the asked number of times, then carries on', () async {
    final hifz = await ready();
    expect(await hifz.repeatAyah(3, times: 2), isTrue);
    expect(h.audio.seekedTo, const Duration(seconds: 10));
    expect(h.container.read(hifzControllerProvider)?.from, 3);

    await at(10100);
    await at(14900);
    expect(h.audio.calls.where((c) => c == 'seek'), hasLength(2));
    expect(h.container.read(hifzControllerProvider)?.completed, 1);

    await at(10050);
    await at(14950);
    expect(h.container.read(hifzControllerProvider), isNull, reason: 'done');
    expect(h.audio.calls.where((c) => c == 'seek'), hasLength(2));
  });

  test('loops a range until stopped', () async {
    final hifz = await ready();
    await hifz.loopRange(2, 4);
    expect(h.audio.seekedTo, const Duration(seconds: 5));
    for (var i = 0; i < 4; i++) {
      await at(6000);
      await at(19900);
    }
    expect(h.audio.calls.where((c) => c == 'seek'), hasLength(5));
    expect(h.container.read(hifzControllerProvider)?.completed, 4);
    hifz.stop();
    await at(6000);
    await at(19900);
    expect(h.audio.calls.where((c) => c == 'seek'), hasLength(5));
  });

  test('a pause between repeats pauses, then seeks and resumes', () {
    fakeAsync((async) {
      late HifzController hifz;
      ready().then((c) => hifz = c);
      async.elapse(const Duration(milliseconds: 100));
      hifz.repeatAyah(1, times: null, gap: const Duration(seconds: 2));
      async.elapse(const Duration(milliseconds: 100));
      h.audio.calls.clear();
      h.position.add(const Duration(milliseconds: 500));
      async.flushMicrotasks();
      h.position.add(const Duration(milliseconds: 4900));
      async.flushMicrotasks();
      expect(h.audio.calls, ['pause']);
      async.elapse(const Duration(seconds: 2));
      expect(h.audio.calls, ['pause', 'seek', 'resume']);
    });
  });

  test('starts the recitation when it is not loaded', () async {
    final hifz = await ready(loaded: false);
    await hifz.repeatAyah(5);
    expect(h.audio.calls.first, 'playQueue');
    expect(h.audio.seekedTo, const Duration(seconds: 20));
  });

  test('stops when another track takes over', () async {
    final hifz = await ready();
    await hifz.repeatAyah(2);
    final rec = h.container.read(surahRecitationProvider).value!;
    h.queue.add(QueueState(queue: rec.queue, currentIndex: 1));
    await h.settle();
    expect(h.container.read(hifzControllerProvider), isNull);
  });

  test('seeking away ends the loop', () async {
    final hifz = await ready();
    await hifz.repeatAyah(2);
    await at(6000);
    await at(30000);
    expect(h.container.read(hifzControllerProvider), isNull);
  });

  test('without timings nothing happens', () async {
    h = RecitationHarness([quranTrack(1)]);
    await h.ready();
    final hifz = h.container.read(hifzControllerProvider.notifier);
    expect(await hifz.repeatAyah(1), isFalse);
    expect(h.audio.calls, isEmpty);
  });
}
