// A play that cannot start, or breaks off, never reads as playing: the
// state goes back to paused and one calm line says why.
import 'dart:async';

import 'package:deen_audio/core/audio/audio_engine.dart';
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/engine_playlist.dart';
import 'package:deen_audio/core/audio/playback_error.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i, {String? url}) => Track()
  ..id = i
  ..title = 'Surah $i'
  ..type = TrackType.quran
  ..trackKey = 'dl:$i'
  ..filePath = url ?? '/m/$i.mp3';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeAudioEngine engine;
  late DeenAudioHandler handler;

  setUp(() {
    engine = FakeAudioEngine();
    handler = DeenAudioHandler(engine: engine);
  });

  group('a file that cannot be opened', () {
    test('is named, with playback paused', () async {
      await handler.playQueue([_t(1)]);
      expect(engine.playing, isTrue);
      engine.failPaths.add('/m/2.mp3');
      await handler.playQueue([_t(2)]);
      await _settle();
      expect(engine.playing, isFalse, reason: 'was playing the old queue');
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.error?.kind, PlaybackErrorKind.cannotOpen);
      expect(
        handler.error?.message(),
        "Couldn't open Surah 2. The file may have been moved.",
      );
    });

    test('the line goes once something plays again', () async {
      engine.failPaths.add('/m/1.mp3');
      await handler.playQueue([_t(1)]);
      expect(handler.error, isNotNull);
      await handler.playQueue([_t(2)]);
      expect(handler.error, isNull);
      expect(engine.playing, isTrue);
    });

    test(
      'a stream that cannot be opened says to check the connection',
      () async {
        const url = 'https://example.com/audio/001.mp3';
        engine.failPaths.add(url);
        await handler.playQueue([_t(1, url: url)]);
        expect(handler.error?.kind, PlaybackErrorKind.cannotStream);
        expect(
          handler.error?.message(),
          "Couldn't stream Surah 1. Check the connection and press play.",
        );
      },
    );

    test('pressing play tries again', () async {
      engine.failPaths.add('/m/1.mp3');
      await handler.playQueue([_t(1)]);
      engine.failPaths.clear();
      engine.calls.clear();
      await handler.play();
      expect(engine.calls, ['load 0 0', 'play']);
      expect(handler.error, isNull);
    });

    test('a load that never answers gives up, and is cancelled', () {
      fakeAsync((async) {
        engine.loadGate = Completer<void>();
        handler.playQueue([_t(1, url: 'https://example.com/a.mp3')]);
        async.elapse(EnginePlaylist.loadTimeout - const Duration(seconds: 1));
        expect(handler.error, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(handler.error?.kind, PlaybackErrorKind.cannotStream);
        expect(engine.calls, contains('stop'));
        expect(handler.playbackState.value.playing, isFalse);
      });
    });
  });

  test('no audio engine at all is said plainly', () async {
    final handler = DeenAudioHandler(engine: _NoBackend());
    await handler.playQueue([_t(1)]);
    expect(handler.error?.kind, PlaybackErrorKind.engineMissing);
    expect(
      handler.error?.message(platform: TargetPlatform.linux, isWeb: false),
      'Nothing can play yet. Install libmpv2, then restart Deen Audio.',
    );
    expect(
      handler.error?.message(platform: TargetPlatform.windows, isWeb: false),
      "The audio engine didn't start, so nothing can play.",
    );
  });

  group('a refused play (browser autoplay policy)', () {
    test('goes back to paused and says so', () async {
      engine.refusePlay = true;
      await handler.playQueue([_t(1)]);
      await _settle();
      expect(engine.playing, isFalse);
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.error?.kind, PlaybackErrorKind.refused);
      expect(
        handler.error?.message(isWeb: true),
        'The browser held playback back. Press play to start.',
      );
    });

    test('the next press that works clears the line', () async {
      engine.refusePlay = true;
      await handler.playQueue([_t(1)]);
      await _settle();
      engine.refusePlay = false;
      await handler.play();
      await _settle();
      expect(engine.playing, isTrue);
      expect(handler.error, isNull);
    });

    test('a refused resume after an athan owes nothing more', () async {
      await handler.playQueue([_t(1)]);
      await handler.pauseForAlert();
      engine.refusePlay = true;
      expect(await handler.resumeAfterAlert(), isTrue);
      await _settle();
      expect(engine.playing, isFalse);
      expect(await handler.resumeAfterAlert(), isFalse);
    });
  });

  group('playback that breaks off (offline while streaming)', () {
    const url = 'https://example.com/audio/001.mp3';

    test('reads as paused, with the reason', () async {
      await handler.playQueue([_t(1, url: url)]);
      engine.setPosition(const Duration(seconds: 80));
      engine.breakOff();
      await _settle();
      expect(engine.playing, isFalse);
      expect(handler.playbackState.value.playing, isFalse);
      expect(handler.error?.kind, PlaybackErrorKind.stopped);
      expect(
        handler.error?.message(),
        'Streaming stopped. Check the connection and press play.',
      );
    });

    test('play picks up from where it stopped', () async {
      await handler.playQueue([_t(1, url: url)]);
      engine.setPosition(const Duration(seconds: 80));
      engine.breakOff();
      await _settle();
      engine.calls.clear();
      await handler.play();
      expect(engine.calls, ['load 0 80', 'play']);
      expect(handler.error, isNull);
    });

    test('stopping on purpose is not a failure', () async {
      await handler.playQueue([_t(1)]);
      await handler.stop();
      await _settle();
      expect(handler.error, isNull);
    });
  });

  test('the error reaches the UI through a provider', () async {
    final container = ProviderContainer(
      overrides: [audioHandlerProvider.overrideWithValue(handler)],
    );
    addTearDown(container.dispose);
    container.listen(playbackErrorProvider, (_, __) {});
    await _settle();
    expect(container.read(playbackErrorProvider).valueOrNull, isNull);
    engine.failPaths.add('/m/1.mp3');
    await handler.playQueue([_t(1)]);
    await _settle();
    expect(
      container.read(playbackErrorProvider).valueOrNull?.kind,
      PlaybackErrorKind.cannotOpen,
    );
  });

  test('iOS browsers do not honour the volume; everything else does', () {
    expect(
      platformHonoursVolume(isWeb: true, platform: TargetPlatform.iOS),
      isFalse,
    );
    expect(
      platformHonoursVolume(isWeb: true, platform: TargetPlatform.android),
      isTrue,
    );
    expect(
      platformHonoursVolume(isWeb: false, platform: TargetPlatform.iOS),
      isTrue,
    );
    expect(
      platformHonoursVolume(isWeb: false, platform: TargetPlatform.linux),
      isTrue,
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(volumeControlSupportedProvider), isTrue);
  });
}

/// An engine with no backend behind it: every load fails the way a missing
/// libmpv does.
class _NoBackend extends FakeAudioEngine {
  @override
  Future<bool> load(List<String> paths, {int index = 0, Duration? position}) =>
      throw const EngineUnavailableException('no implementation found');
}
