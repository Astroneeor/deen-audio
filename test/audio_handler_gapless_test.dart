// The handler loads a queue once as a gapless playlist and turns skips into
// seeks, following the engine when it advances by itself.
import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_engine.dart';
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/queue_manager.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i) => Track()
  ..id = i
  ..title = 'Track $i'
  ..type = TrackType.quran
  ..trackKey = 'lib:$i.mp3'
  ..filePath = '/m/$i.mp3';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAudioEngine engine;
  late DeenAudioHandler handler;

  setUp(() {
    engine = FakeAudioEngine();
    handler = DeenAudioHandler(engine: engine);
  });

  test('a queue is loaded once, as a whole, at the start index', () async {
    await handler.playQueue([_t(1), _t(2), _t(3)], startIndex: 1);
    expect(engine.loadedPaths, ['/m/1.mp3', '/m/2.mp3', '/m/3.mp3']);
    expect(engine.calls, ['load 1 0', 'play']);
    expect(handler.mediaItem.value?.id, '/m/2.mp3');
  });

  test('skipping seeks within the playlist instead of reloading', () async {
    await handler.playQueue([_t(1), _t(2), _t(3)]);
    engine.calls.clear();
    await handler.skipToNext();
    await handler.skipToNext();
    expect(engine.calls, ['seek 0 @1', 'play', 'seek 0 @2', 'play']);
    expect(handler.queueManager.state.currentIndex, 2);
    expect(handler.mediaItem.value?.id, '/m/3.mp3');
  });

  test('previous restarts the track after 3 s, else goes back', () async {
    await handler.playQueue([_t(1), _t(2)], startIndex: 1);
    engine.setPosition(const Duration(seconds: 10));
    engine.calls.clear();
    await handler.skipToPrevious();
    expect(engine.calls, ['seek 0']);
    await handler.skipToPrevious();
    expect(handler.queueManager.state.currentIndex, 0);
  });

  test('the queue follows a gapless advance by the engine', () async {
    await handler.playQueue([_t(1), _t(2)]);
    engine.advanceTo(1);
    await _settle();
    expect(handler.queueManager.state.currentIndex, 1);
    expect(handler.mediaItem.value?.id, '/m/2.mp3');
    expect(engine.calls.where((c) => c.startsWith('load')), hasLength(1));
  });

  test('the end of the playlist clears the queue', () async {
    await handler.playQueue([_t(1)]);
    engine.complete();
    await _settle();
    await _settle();
    expect(handler.queueManager.state.queue, isEmpty);
    expect(handler.mediaItem.value, isNull);
  });

  test('repeat is played by the engine loop', () async {
    await handler.setRepeatMode(AudioServiceRepeatMode.one);
    expect(engine.loop, EngineLoop.one);
    await handler.setRepeatMode(AudioServiceRepeatMode.all);
    expect(engine.loop, EngineLoop.all);
    expect(handler.queueManager.state.repeatMode, RepeatMode.all);
  });

  test('shuffle re-sends the queue keeping track and position', () async {
    await handler.playQueue([_t(1), _t(2), _t(3)], startIndex: 2);
    engine.setPosition(const Duration(seconds: 42));
    engine.calls.clear();
    await handler.setShuffleMode(AudioServiceShuffleMode.all);
    expect(engine.calls, ['load 0 42', 'play']);
    expect(engine.loadedPaths.first, '/m/3.mp3');
  });

  test('add to queue appends without reloading; play next inserts', () async {
    await handler.playQueue([_t(1), _t(2)]);
    engine.calls.clear();
    await handler.addToQueue(_t(3));
    expect(engine.calls, ['append /m/3.mp3']);
    await handler.playNext(_t(4));
    expect(
      handler.queueManager.state.queue.map((t) => t.id),
      [1, 4, 2, 3],
    );
    expect(engine.loadedPaths[1], '/m/4.mp3');
  });

  test('a restored session loads paused at its position', () async {
    await handler.restoreSession(
      [_t(1), _t(2)],
      index: 1,
      position: const Duration(seconds: 30),
    );
    expect(engine.calls, ['load 1 30']);
    expect(engine.playing, isFalse);
    expect(handler.mediaItem.value?.id, '/m/2.mp3');
    await handler.play();
    expect(engine.playing, isTrue);
  });

  test('a user-started track begins at its resume position', () async {
    handler.resumeFor = (t) =>
        t.id == 2 ? const Duration(minutes: 5) : null;
    await handler.playQueue([_t(1), _t(2)], startIndex: 1);
    expect(engine.calls.first, 'load 1 300');
    engine.setPosition(Duration.zero);
    engine.calls.clear();
    await handler.skipToPrevious();
    expect(engine.calls.first, 'seek 0 @0');
  });

  test('a file that cannot be opened reports an error state', () async {
    engine.failPaths.add('/m/1.mp3');
    await handler.playQueue([_t(1)]);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.error,
    );
  });

  test('a fade scales the engine volume but not the user volume', () async {
    await handler.setVolume(0.8);
    await handler.setFadeLevel(0.5);
    expect(engine.volume, closeTo(0.4, 1e-9));
    expect(handler.volume, 0.8);
  });

  test('speed is clamped and rounded to 0.05 steps', () async {
    await handler.setSpeed(1.234);
    expect(engine.speed, 1.25);
    await handler.setSpeed(3);
    expect(engine.speed, 2.0);
    await handler.setSpeed(0.1);
    expect(engine.speed, 0.5);
  });
}
