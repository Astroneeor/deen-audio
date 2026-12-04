// The sleep timer fades out over its last 10 s and pauses; the end-of-track
// mode pauses when the current track ends.
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/sleep_timer.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i) => Track()
  ..title = 'T$i'
  ..type = TrackType.quran
  ..filePath = '/m/$i.mp3';

void main() {
  late FakeAudioEngine engine;
  late AudioPlayerService svc;

  setUp(() {
    engine = FakeAudioEngine();
    svc = AudioPlayerService(DeenAudioHandler(engine: engine));
  });

  test('counts down, fades over the last 10 s, pauses, restores volume', () {
    fakeAsync((async) {
      final t0 = DateTime.utc(2026, 12, 1, 22);
      final timer = SleepTimerController(svc, now: () => t0.add(async.elapsed));
      svc.playQueue([_t(1)]);
      svc.setVolume(0.8);
      async.flushMicrotasks();

      timer.start(const Duration(minutes: 15));
      expect(timer.state.active, isTrue);
      expect(timer.state.endsAt, t0.add(const Duration(minutes: 15)));

      async.elapse(const Duration(minutes: 14, seconds: 50));
      expect(engine.volume, closeTo(0.8, 0.01));
      async.elapse(const Duration(seconds: 5));
      expect(engine.volume, closeTo(0.4, 0.05));
      expect(engine.playing, isTrue);

      async.elapse(const Duration(seconds: 6));
      expect(engine.playing, isFalse);
      expect(timer.state.active, isFalse);
      expect(engine.volume, closeTo(0.8, 1e-9));
      expect(svc.volume, 0.8);
    });
  });

  test('cancelling puts the volume back at once', () {
    fakeAsync((async) {
      final t0 = DateTime.utc(2026);
      final timer = SleepTimerController(svc, now: () => t0.add(async.elapsed));
      timer.start(const Duration(seconds: 12));
      async.elapse(const Duration(seconds: 7));
      expect(engine.volume, lessThan(1));
      timer.cancel();
      expect(engine.volume, 1);
      async.elapse(const Duration(seconds: 10));
      expect(timer.state.active, isFalse);
    });
  });

  test('end of track fades out its last seconds, then pauses when the next '
      'track starts', () async {
    await svc.playQueue([_t(1), _t(2)]);
    final timer = SleepTimerController(svc);
    engine.setDuration(const Duration(minutes: 5));
    timer.startEndOfTrack();
    expect(timer.state.endOfTrack, isTrue);

    engine.setPosition(const Duration(minutes: 4, seconds: 55));
    await Future<void>.delayed(Duration.zero);
    expect(engine.volume, closeTo(0.5, 0.05));

    engine.advanceTo(1);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(engine.playing, isFalse);
    expect(timer.state.active, isFalse);
    expect(engine.volume, 1);
  });

  test(
    'shuffling during an end-of-track timer does not end it early',
    () async {
      await svc.playQueue([_t(1), _t(2), _t(3)], startIndex: 2);
      final timer = SleepTimerController(svc);
      engine.setDuration(const Duration(minutes: 5));
      timer.startEndOfTrack();

      // The playing track moves to index 0 of the shuffled order, and back.
      await svc.setShuffleEnabled(true);
      await Future<void>.delayed(Duration.zero);
      expect(svc.queueState.currentIndex, 0);
      expect(timer.state.endOfTrack, isTrue);
      expect(engine.playing, isTrue);
      await svc.setShuffleEnabled(false);
      await Future<void>.delayed(Duration.zero);
      expect(timer.state.endOfTrack, isTrue);
      expect(engine.playing, isTrue);

      // Reordering other rows does not end it either; the track ending does.
      await svc.moveInQueue(0, 1);
      await Future<void>.delayed(Duration.zero);
      expect(timer.state.endOfTrack, isTrue);
      engine.advanceTo(0);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(timer.state.active, isFalse);
      expect(engine.playing, isFalse);
    },
  );

  test('end of track with nothing playing does nothing', () {
    final timer = SleepTimerController(svc);
    timer.startEndOfTrack();
    expect(timer.state.active, isFalse);
  });
}
