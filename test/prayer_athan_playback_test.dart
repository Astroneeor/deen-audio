import 'dart:async';

import 'package:deen_audio/features/prayer/data/athan_playback.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records calls; each alert plays until [finish] or stopAlert.
class _Audio implements AlertAudio {
  _Audio({this.playing = false});

  bool playing;
  final calls = <String>[];
  Completer<void>? _alert;

  void finish() => _alert?.complete();

  @override
  bool get isPlaying => playing;

  bool _held = false;

  @override
  Future<void> pauseForAlert() async {
    playing = false;
    _held = true;
    calls.add('pause');
  }

  /// Something paused on purpose during the alert (the sleep timer, the
  /// user, a media key): the player then owes no resume.
  void pausedOnPurpose() => _held = false;

  @override
  Future<void> resumeAfterAlert() async {
    if (!_held) return;
    _held = false;
    playing = true;
    calls.add('resume');
  }

  @override
  Future<void> playAlert(String path) {
    if (_alert?.isCompleted == false) _alert!.complete();
    calls.add('alert:$path');
    final c = _alert = Completer<void>();
    return c.future;
  }

  @override
  Future<void> stopAlert() async {
    calls.add('stopAlert');
    if (_alert?.isCompleted == false) _alert!.complete();
  }
}

void main() {
  test('athan over recitation: pause, play, resume', () async {
    final audio = _Audio(playing: true);
    final done = AthanPlayback(audio).playAthan('a.mp3', resumeAfter: true);
    await pumpEventQueue();
    expect(audio.calls, ['pause', 'alert:a.mp3']);
    audio.finish();
    await done;
    expect(audio.calls, ['pause', 'alert:a.mp3', 'resume']);
  });

  test('resume turned off: recitation stays paused', () async {
    final audio = _Audio(playing: true);
    final done = AthanPlayback(audio).playAthan('a.mp3', resumeAfter: false);
    await pumpEventQueue();
    audio.finish();
    await done;
    expect(audio.calls, ['pause', 'alert:a.mp3']);
  });

  test('a pause made on purpose during the athan is not undone', () async {
    final audio = _Audio(playing: true);
    final done = AthanPlayback(audio).playAthan('a.mp3', resumeAfter: true);
    await pumpEventQueue();
    audio.pausedOnPurpose(); // the sleep timer ran out, or a media key
    audio.finish();
    await done;
    expect(audio.calls, ['pause', 'alert:a.mp3']);
    expect(audio.playing, isFalse);
  });

  test('nothing playing: nothing to pause or resume', () async {
    final audio = _Audio();
    final done = AthanPlayback(audio).playAthan('a.mp3', resumeAfter: true);
    await pumpEventQueue();
    audio.finish();
    await done;
    expect(audio.calls, ['alert:a.mp3']);
  });

  test('"Stop athan" ends it early and still resumes', () async {
    final audio = _Audio(playing: true);
    final playback = AthanPlayback(audio);
    final done = playback.playAthan('a.mp3', resumeAfter: true);
    await pumpEventQueue();
    await playback.stop();
    await done;
    expect(audio.calls, ['pause', 'alert:a.mp3', 'stopAlert', 'resume']);
  });

  test('a second athan during the first resumes once, at the end', () async {
    final audio = _Audio(playing: true);
    final playback = AthanPlayback(audio);
    final first = playback.playAthan('a.mp3', resumeAfter: true);
    await pumpEventQueue();
    final second = playback.playAthan('b.mp3', resumeAfter: true);
    await pumpEventQueue();
    await first;
    expect(audio.calls.where((c) => c == 'resume'), isEmpty);
    audio.finish();
    await second;
    expect(audio.calls, ['pause', 'alert:a.mp3', 'alert:b.mp3', 'resume']);
  });

  test('a chime plays over recitation without pausing it', () async {
    final audio = _Audio(playing: true);
    final done = AthanPlayback(audio).playChime('c.wav');
    await pumpEventQueue();
    audio.finish();
    await done;
    expect(audio.calls, ['alert:c.wav']);
  });
}
