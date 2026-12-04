// The queue and the engine's playlist stay on the same track: play-next
// lands where the queue has it, and nothing done while a load is running
// is lost.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:deen_audio/core/audio/audio_engine.dart';
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/track_location.dart';
import 'package:deen_audio/core/audio/track_source.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i, {String? url}) => Track()
  ..id = i
  ..title = 'Track $i'
  ..type = TrackType.quran
  ..trackKey = 'lib:$i.mp3'
  ..filePath = url ?? '/m/$i.mp3';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('insert as append-then-move', () {
    /// What a backend's playlist looks like after the workaround.
    List<int> insertInto(int length, int index) {
      final list = [for (var i = 0; i < length; i++) i, 99];
      final move = moveAfterAppend(list.length, index);
      if (move != null) list.insert(move.to, list.removeAt(move.from));
      return list;
    }

    test('moves the appended item from the end to the index', () {
      expect(moveAfterAppend(5, 1), (from: 4, to: 1));
      expect(insertInto(4, 1), [0, 99, 1, 2, 3]);
      expect(insertInto(4, 0), [99, 0, 1, 2, 3]);
      expect(insertInto(4, 3), [0, 1, 2, 99, 3]);
    });

    test('never moves from past the end (the backend bug it replaces)', () {
      for (var length = 1; length <= 6; length++) {
        for (var index = 0; index <= length; index++) {
          final move = moveAfterAppend(length + 1, index);
          if (move == null) continue;
          expect(move.from, length, reason: 'the last valid index');
          expect(move.to, lessThan(move.from));
        }
      }
    });

    test('sends no move when the item is already in place', () {
      expect(moveAfterAppend(5, 4), isNull, reason: 'insert at the end');
      expect(moveAfterAppend(1, 0), isNull, reason: 'the only item');
      expect(insertInto(3, 3), [0, 1, 2, 99]);
    });

    test('an index out of range leaves the item at the end', () {
      expect(moveAfterAppend(5, 9), isNull);
      expect(moveAfterAppend(5, -1), isNull);
    });
  });

  group('local or remote is decided in one place', () {
    test('http(s) URLs stream, everything else is a file', () {
      expect(isRemoteAudio('https://example.com/a.mp3'), isTrue);
      expect(isRemoteAudio('HTTP://example.com/a.mp3'), isTrue);
      expect(isRemoteAudio('/home/me/HalalAudio/a.mp3'), isFalse);
      expect(isRemoteAudio(r'C:\Audio\https\a.mp3'), isFalse);
      expect(isRemoteAudio('file:///a.mp3'), isFalse);
      expect(isRemoteAudio(''), isFalse);
    });

    test('a track location resolves to the matching source', () {
      final remote = TrackSource.of('https://example.com/a.mp3');
      expect(remote, isA<RemoteTrackSource>());
      expect((remote as RemoteTrackSource).url, 'https://example.com/a.mp3');
      final local = TrackSource.of('/m/a.mp3');
      expect(local, isA<LocalTrackSource>());
      expect((local as LocalTrackSource).filePath, '/m/a.mp3');
    });
  });

  group('handler', () {
    late FakeAudioEngine engine;
    late DeenAudioHandler handler;

    setUp(() {
      engine = FakeAudioEngine();
      handler = DeenAudioHandler(engine: engine);
    });

    void expectInStep() {
      final q = handler.queueManager.state;
      expect(engine.loadedPaths, [for (final t in q.queue) t.filePath]);
      expect(engine.currentIndex, q.currentIndex);
    }

    test('play next sits right after the current track in both', () async {
      await handler.playQueue([_t(1), _t(2), _t(3)], startIndex: 1);
      await handler.playNext(_t(9));
      expectInStep();
      expect(engine.loadedPaths[2], '/m/9.mp3');
      engine.advanceTo(2);
      await _settle();
      expect(handler.mediaItem.value?.id, '/m/9.mp3');
    });

    test('a skip during a shuffle reload is not lost', () async {
      await handler.playQueue([_t(1), _t(2), _t(3)]);
      engine.loadGate = Completer<void>();
      final shuffling = handler.setShuffleMode(AudioServiceShuffleMode.all);
      await _settle();
      final skipping = handler.skipToNext();
      await _settle();
      engine.loadGate!.complete();
      await Future.wait([shuffling, skipping]);
      await _settle();
      expectInStep();
      expect(handler.queueManager.state.currentIndex, 1);
      expect(
        handler.mediaItem.value?.id,
        handler.queueManager.state.currentTrack?.filePath,
      );
      expect(engine.playing, isTrue);
    });

    test('a queue tap during a first load is not lost', () async {
      engine.loadGate = Completer<void>();
      final first = handler.playQueue([_t(1), _t(2), _t(3)]);
      await _settle();
      final tap = handler.skipToQueueItem(2);
      await _settle();
      engine.loadGate!.complete();
      await Future.wait([first, tap]);
      expectInStep();
      expect(engine.currentIndex, 2);
    });

    test('the queue follows an engine that moved on during the load', () async {
      // The start track's file is gone and the backend went to the next one.
      engine.indexAfterLoad = 1;
      await handler.playQueue([_t(1), _t(2), _t(3)]);
      expectInStep();
      expect(handler.queueManager.state.currentIndex, 1);
      expect(handler.mediaItem.value?.id, '/m/2.mp3');
    });

    test('a track queued during a load reaches the engine', () async {
      engine.loadGate = Completer<void>();
      final loading = handler.playQueue([_t(1), _t(2)]);
      await _settle();
      await handler.addToQueue(_t(3));
      await handler.playNext(_t(9));
      engine.loadGate!.complete();
      await loading;
      expectInStep();
      expect(engine.loadedPaths, [
        '/m/1.mp3',
        '/m/9.mp3',
        '/m/2.mp3',
        '/m/3.mp3',
      ]);
      expect(engine.playing, isTrue);
    });

    test('a pause while the track is still opening holds', () async {
      engine.loadGate = Completer<void>();
      final loading = handler.playQueue([
        _t(1, url: 'https://example.com/a.mp3'),
      ]);
      await _settle();
      await handler.pause(); // the user, a media key, the sleep timer, athan
      engine.loadGate!.complete();
      await loading;
      expect(engine.calls, isNot(contains('play')));
      expect(engine.playing, isFalse);
      await handler.play();
      expect(engine.playing, isTrue);
    });

    test('play after that pause, still opening, starts it after all', () async {
      engine.loadGate = Completer<void>();
      final loading = handler.playQueue([_t(1)]);
      await _settle();
      await handler.pause();
      await handler.play();
      engine.loadGate!.complete();
      await loading;
      expect(engine.playing, isTrue);
    });

    test('a skip to a track with a resume position opens it there', () async {
      handler.resumeFor = (t) => t.id == 2 ? const Duration(minutes: 12) : null;
      await handler.playQueue([_t(1), _t(2), _t(3)]);
      engine.calls.clear();
      await handler.skipToNext();
      expect(engine.calls, ['load 1 720', 'play']);
      engine.calls.clear();
      await handler.skipToNext();
      expect(engine.calls, ['seek 0 @2', 'play'], reason: 'no resume: gapless');
    });

    test('a restored stream is not opened until play is pressed', () async {
      const url = 'https://example.com/audio/002.mp3';
      await handler.restoreSession(
        [_t(1), _t(2, url: url)],
        index: 1,
        position: const Duration(seconds: 90),
      );
      expect(engine.calls, isEmpty, reason: 'nothing reaches the network');
      expect(handler.mediaItem.value?.id, url);
      expect(handler.positionKnown, isFalse);
      await handler.play();
      expect(engine.calls, ['load 1 90', 'play']);
      expect(handler.positionKnown, isTrue);
    });
  });
}
