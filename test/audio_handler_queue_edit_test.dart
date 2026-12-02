// Queue panel edits (remove, move, play next) change the loaded gapless
// playlist in place, and each started track is reported once (play history).
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i, {int duration = 0}) => Track()
  ..id = i
  ..title = 'Track $i'
  ..type = TrackType.quran
  ..trackKey = 'lib:$i.mp3'
  ..filePath = '/m/$i.mp3'
  ..duration = duration;

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAudioEngine engine;
  late DeenAudioHandler handler;

  setUp(() {
    engine = FakeAudioEngine();
    handler = DeenAudioHandler(engine: engine);
  });

  List<int> ids() => handler.queueManager.state.queue.map((t) => t.id).toList();

  test(
    'removing an entry removes it from the playlist without a reload',
    () async {
      await handler.playQueue([_t(1), _t(2), _t(3), _t(4)], startIndex: 2);
      engine.calls.clear();
      await handler.removeFromQueue(0);
      await _settle();
      expect(engine.calls, ['remove 0']);
      expect(ids(), [2, 3, 4]);
      expect(handler.queueManager.state.currentIndex, 1);
      expect(engine.loadedPaths, ['/m/2.mp3', '/m/3.mp3', '/m/4.mp3']);
      expect(engine.currentIndex, 1);
    },
  );

  test('the current track is never removed', () async {
    await handler.playQueue([_t(1), _t(2)]);
    engine.calls.clear();
    await handler.removeFromQueue(0);
    expect(engine.calls, isEmpty);
    expect(ids(), [1, 2]);
  });

  test(
    'moving an entry moves it in the playlist; current keeps playing',
    () async {
      await handler.playQueue([_t(1), _t(2), _t(3)], startIndex: 1);
      engine.calls.clear();
      await handler.moveInQueue(2, 0);
      await _settle();
      expect(engine.calls, ['move 2>0']);
      expect(ids(), [3, 1, 2]);
      expect(engine.loadedPaths, ['/m/3.mp3', '/m/1.mp3', '/m/2.mp3']);
      expect(handler.queueManager.state.currentTrack?.id, 2);
      expect(engine.currentIndex, 2);
    },
  );

  test('play next inserts in place; on an empty queue it starts', () async {
    await handler.playNext(_t(1));
    expect(engine.calls, ['load 0 0', 'play']);
    await handler.addToQueue(_t(2));
    engine.calls.clear();
    await handler.playNext(_t(3));
    expect(engine.calls, ['insert 1 /m/3.mp3']);
    expect(ids(), [1, 3, 2]);
  });

  test(
    'each started track is reported once, restored sessions on play',
    () async {
      final started = <String>[];
      handler.onTrackStarted = (t, d) => started.add('${t.id} ${d?.inSeconds}');
      await handler.restoreSession([_t(1, duration: 60000), _t(2)]);
      expect(started, isEmpty);
      await handler.play();
      expect(started, ['1 60']);
      await handler.pause();
      await handler.play();
      expect(started, ['1 60']);
      // A scanned file without a duration waits for the measured one.
      engine.advanceTo(1);
      await _settle();
      expect(started, ['1 60']);
      engine.setDuration(const Duration(seconds: 90));
      await _settle();
      expect(started, ['1 60', '2 90']);
    },
  );
}
