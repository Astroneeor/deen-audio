// The real JustAudioEngine against a stand-in for just_audio's native side:
// what it sends to the backend for an insert, and how a file that cannot be
// opened is reported whichever way the backend says so.
import 'package:deen_audio/core/audio/audio_engine.dart';
import 'package:deen_audio/core/audio/just_audio_engine.dart';
import 'package:deen_audio/core/audio/playback_error.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_just_audio_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJustAudioPlatform platform;
  late JustAudioEngine engine;

  setUp(() {
    platform = FakeJustAudioPlatform()..install();
    engine = JustAudioEngine();
  });

  tearDown(() async {
    await engine.dispose();
    platform.uninstall();
  });

  List<String> paths(int n) => [for (var i = 0; i < n; i++) '/m/$i.mp3'];

  group('insert reaches the backend as append, then move', () {
    test('in the middle: added at the end, moved to the index', () async {
      expect(await engine.load(paths(4), index: 1), isTrue);
      await engine.insert(2, '/m/9.mp3');

      final edits = platform.edits;
      expect(
        [for (final c in edits) c.method],
        ['concatenatingInsertAll', 'concatenatingMove'],
      );
      final added = edits[0].arguments as Map;
      expect(added['index'], 4, reason: 'appended, never inserted in place');
      expect(added['children'], hasLength(1));
      expect((added['children'] as List).single['uri'], 'file:///m/9.mp3');
      final moved = edits[1].arguments as Map;
      expect(moved['currentIndex'], 4, reason: 'the last valid index');
      expect(moved['newIndex'], 2);
    });

    test('at the front', () async {
      await engine.load(paths(3));
      await engine.insert(0, '/m/9.mp3');
      final moved = platform.callsTo('concatenatingMove').single.arguments;
      expect((moved as Map)['currentIndex'], 3);
      expect(moved['newIndex'], 0);
    });

    test('at the end: appended, and no move is sent', () async {
      await engine.load(paths(3));
      await engine.insert(3, '/m/9.mp3');
      expect(platform.callsTo('concatenatingInsertAll'), hasLength(1));
      expect(platform.callsTo('concatenatingMove'), isEmpty);
    });

    test('with nothing loaded, nothing is sent', () async {
      await engine.insert(0, '/m/9.mp3');
      expect(platform.calls, isEmpty);
    });
  });

  group('a file the backend cannot open', () {
    final track = Track()
      ..title = 'Surah 2'
      ..type = TrackType.quran
      ..filePath = '/m/gone.mp3';

    Future<Object> loadError() async {
      try {
        await engine.load(['/m/gone.mp3']);
      } catch (e) {
        return e;
      }
      fail('the load should not succeed');
    }

    test('is a load failure when the load call says so', () async {
      platform.loadError = PlatformException(code: '0', message: 'no file');
      final error = await loadError();
      expect(error, isA<EngineLoadException>());
      expect(
        PlaybackError.forLoad(track, error).kind,
        PlaybackErrorKind.cannotOpen,
      );
    });

    test('is still a load failure when the event channel says so first, '
        'not a missing engine', () async {
      platform.eventError = PlatformException(code: 'x', message: 'no file');
      platform.loadError = PlatformException(code: '0', message: 'no file');
      final error = await loadError();
      expect(error, isA<EngineLoadException>());
      expect(
        PlaybackError.forLoad(track, error).message(),
        "Couldn't open Surah 2. The file may have been moved.",
      );
    });

    test('an event-channel error does not fail a load that opens', () async {
      platform.eventError = PlatformException(code: 'x', message: 'hiccup');
      expect(await engine.load(paths(2)), isTrue);
    });

    test('an error left over from an earlier load does not fail the '
        'next one', () async {
      platform.eventError = PlatformException(code: 'x', message: 'no file');
      platform.loadError = PlatformException(code: '0', message: 'no file');
      await loadError();
      platform.loadError = null;
      platform.eventError = null;
      expect(await engine.load(paths(2)), isTrue);
    });
  });
}
