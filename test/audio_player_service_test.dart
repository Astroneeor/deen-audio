// Service-level behaviour: accumulated seeking, mute, speed and repeat steps.
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i) => Track()
  ..title = 'T$i'
  ..type = TrackType.nasheed
  ..filePath = '/m/$i.mp3';

void main() {
  late FakeAudioEngine engine;
  late AudioPlayerService svc;

  setUp(() {
    engine = FakeAudioEngine();
    svc = AudioPlayerService(DeenAudioHandler(engine: engine));
  });

  test('held seeks accumulate from the pending target, not the stale '
      'position', () {
    fakeAsync((async) {
      engine.setDuration(const Duration(minutes: 10));
      engine.setPosition(const Duration(seconds: 60));
      svc.seekBy(const Duration(seconds: 10));
      // The engine has not reported the new position yet.
      engine.setPosition(const Duration(seconds: 60));
      svc.seekBy(const Duration(seconds: 10));
      svc.seekBy(const Duration(seconds: 10));
      expect(engine.calls, ['seek 70', 'seek 80', 'seek 90']);

      // Once the keys are released, seeking starts from the position again.
      async.elapse(const Duration(seconds: 1));
      engine.setPosition(const Duration(seconds: 200));
      svc.seekBy(const Duration(seconds: -10));
      expect(engine.calls.last, 'seek 190');
    });
  });

  test('seeking is clamped to the track', () {
    engine.setDuration(const Duration(seconds: 30));
    engine.setPosition(const Duration(seconds: 25));
    svc.seekBy(const Duration(seconds: 10));
    expect(engine.calls.last, 'seek 30');
    svc.seek(const Duration(seconds: 3));
    svc.seekBy(const Duration(seconds: -10));
    expect(engine.calls.last, 'seek 0');
  });

  test('mute remembers the volume', () async {
    await svc.setVolume(0.6);
    await svc.toggleMute();
    expect(svc.volume, 0);
    await svc.toggleMute();
    expect(svc.volume, 0.6);
    await svc.changeVolumeBy(0.5);
    expect(svc.volume, 1.0);
  });

  test('speed steps by 0.05 within 0.5–2.0', () async {
    await svc.changeSpeedBy(0.05);
    expect(engine.speed, 1.05);
    await svc.setSpeed(2.0);
    await svc.changeSpeedBy(0.05);
    expect(engine.speed, 2.0);
  });

  test('repeat cycles off → all → one → off', () async {
    await svc.cycleRepeat();
    expect(svc.queueState.repeatMode, RepeatMode.all);
    await svc.cycleRepeat();
    expect(svc.queueState.repeatMode, RepeatMode.one);
    await svc.cycleRepeat();
    expect(svc.queueState.repeatMode, RepeatMode.none);
  });

  test('toggle play pauses and resumes', () async {
    await svc.playQueue([_t(1)]);
    await svc.togglePlay();
    expect(engine.playing, isFalse);
    await svc.togglePlay();
    expect(engine.playing, isTrue);
  });
}
