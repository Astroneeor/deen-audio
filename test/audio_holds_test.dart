// Pauses the app makes itself (for an athan, for the silence between two
// repeats of a hifz loop) never undo a pause made on purpose: by the sleep
// timer, the user or an OS media key.
import 'dart:async';

import 'package:deen_audio/core/audio/alert_player.dart';
import 'package:deen_audio/core/audio/audio_handler.dart';
import 'package:deen_audio/core/audio/audio_player_service.dart';
import 'package:deen_audio/core/audio/sleep_timer.dart';
import 'package:deen_audio/core/models/track.dart';
import 'package:deen_audio/features/prayer/data/athan_playback.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_audio_engine.dart';

Track _t(int i) => Track()
  ..title = 'T$i'
  ..type = TrackType.quran
  ..filePath = '/m/$i.mp3';

/// An alert that sounds until the test ends it.
class _Alerts extends AlertPlayer {
  Completer<void>? _sounding;

  bool get sounding => _sounding != null;

  void finish() {
    _sounding?.complete();
    _sounding = null;
  }

  @override
  Future<void> play(String filePath) => (_sounding = Completer<void>()).future;

  @override
  Future<void> stop() async => finish();
}

const _ayahStart = Duration(seconds: 10);

void main() {
  late FakeAudioEngine engine;
  late DeenAudioHandler handler;
  late AudioPlayerService svc;
  late _Alerts alerts;
  late AthanPlayback athan;

  setUp(() {
    engine = FakeAudioEngine();
    handler = DeenAudioHandler(engine: engine);
    alerts = _Alerts();
    svc = AudioPlayerService(handler, alerts);
    athan = AthanPlayback(ServiceAlertAudio(svc));
  });

  group('athan over recitation', () {
    test('pauses, sounds, resumes', () async {
      await svc.playQueue([_t(1)]);
      final done = athan.playAthan('a.mp3', resumeAfter: true);
      await pumpEventQueue();
      expect(engine.playing, isFalse);
      alerts.finish();
      await done;
      expect(engine.playing, isTrue);
    });

    test('the sleep timer running out during the athan wins', () {
      fakeAsync((async) {
        final t0 = DateTime.utc(2026, 12, 4, 21);
        final timer = SleepTimerController(
          svc,
          now: () => t0.add(async.elapsed),
        );
        svc.playQueue([_t(1), _t(2)]);
        async.flushMicrotasks();
        timer.start(const Duration(minutes: 30));

        // Isha at minute 28; the timer ends at 30; the athan at 32.
        async.elapse(const Duration(minutes: 28));
        athan.playAthan('a.mp3', resumeAfter: true);
        async.flushMicrotasks();
        expect(engine.playing, isFalse);
        async.elapse(const Duration(minutes: 2, seconds: 1));
        expect(timer.state.active, isFalse);
        async.elapse(const Duration(minutes: 2));
        alerts.finish();
        async.flushMicrotasks();

        expect(engine.playing, isFalse, reason: 'asleep: it stays quiet');
        expect(engine.volume, 1, reason: 'the fade is undone for next time');
      });
    });

    test('a pause from the OS media keys during the athan wins', () async {
      await svc.playQueue([_t(1)]);
      final done = athan.playAthan('a.mp3', resumeAfter: true);
      await pumpEventQueue();
      await handler.pause(); // MPRIS / SMTC call the handler directly
      alerts.finish();
      await done;
      expect(engine.playing, isFalse);
    });

    test('what the user starts during the athan is left alone', () async {
      await svc.playQueue([_t(1)]);
      final done = athan.playAthan('a.mp3', resumeAfter: true);
      await pumpEventQueue();
      await svc.playQueue([_t(2)]);
      await svc.pause();
      alerts.finish();
      await done;
      expect(engine.playing, isFalse, reason: 'their pause stands');
    });
  });

  group('the silence between two repeats', () {
    setUp(() async {
      await svc.playQueue([_t(1), _t(2)]);
      engine.setPosition(const Duration(seconds: 15));
      await svc.pauseForGap(_ayahStart);
      engine.calls.clear();
    });

    test('ends by itself: back to the start of the repeat, playing', () async {
      expect(svc.inGap, isTrue);
      expect(engine.playing, isFalse);
      expect(await svc.resumeFromGap(), isTrue);
      expect(engine.calls, ['seek 10', 'play']);
      expect(svc.inGap, isFalse);
    });

    test('a pause in it holds, ready at the start of the repeat', () async {
      await svc.pause();
      expect(svc.inGap, isFalse);
      expect(await svc.resumeFromGap(), isFalse);
      expect(engine.playing, isFalse);
      expect(engine.position, _ayahStart);
      expect(engine.calls, isNot(contains('play')));
    });

    test('a play in it starts the repeat now, and only once', () async {
      await svc.togglePlay();
      expect(engine.calls, ['seek 10', 'play']);
      expect(await svc.resumeFromGap(), isFalse);
      expect(engine.calls, ['seek 10', 'play']);
    });

    test('the sleep timer running out in it holds', () {
      fakeAsync((async) {
        final t0 = DateTime.utc(2026, 12, 4, 21);
        final timer = SleepTimerController(
          svc,
          now: () => t0.add(async.elapsed),
        );
        timer.start(const Duration(seconds: 3));
        async.elapse(const Duration(seconds: 4));
        expect(timer.state.active, isFalse);
        late bool resumed;
        svc.resumeFromGap().then((r) => resumed = r); // the loop's own timer
        async.flushMicrotasks();
        expect(resumed, isFalse);
        expect(engine.playing, isFalse);
      });
    });

    test('an athan in it waits, then the repeat plays', () async {
      final done = athan.playAthan('a.mp3', resumeAfter: true);
      await pumpEventQueue();
      expect(alerts.sounding, isTrue);
      expect(svc.inGap, isFalse);
      expect(await svc.resumeFromGap(), isFalse, reason: 'not over the athan');
      expect(engine.playing, isFalse);
      alerts.finish();
      await done;
      expect(engine.playing, isTrue);
      expect(engine.position, _ayahStart);
    });

    test('an athan in it, resume off: stays paused', () async {
      final done = athan.playAthan('a.mp3', resumeAfter: false);
      await pumpEventQueue();
      alerts.finish();
      await done;
      expect(await svc.resumeFromGap(), isFalse);
      expect(engine.playing, isFalse);
    });

    test('moving to another track ends it', () async {
      await svc.skipNext();
      expect(svc.inGap, isFalse);
      expect(await svc.resumeFromGap(), isFalse);
      expect(engine.calls, ['seek 0 @1', 'play']);
    });

    test('cancelling it stays paused where it is', () async {
      svc.cancelGap();
      expect(svc.inGap, isFalse);
      await svc.resume();
      expect(engine.calls, ['play'], reason: 'no jump back');
    });
  });
}
