import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';

/// Plays short alert sounds (the athan, the prayer chime) on a player of its
/// own, so the listening queue, the OS media controls and the player bar are
/// left untouched. Part of the core audio engine: features reach it only
/// through [AudioPlayerService].
class AlertPlayer {
  /// Longest an alert may hold playback (a damaged file that never reports
  /// completion must not keep recitation paused for ever).
  static const maxLength = Duration(minutes: 8);

  /// Longest opening the sound file may take.
  static const openTimeout = Duration(seconds: 15);

  AudioPlayer? _player;
  Completer<void>? _done;
  final _playing = BehaviorSubject<bool>.seeded(false);

  /// True while an alert sound is playing.
  Stream<bool> get playingStream => _playing.stream;
  bool get isPlaying => _playing.value;

  /// Plays [filePath] and completes when it ends, fails or is stopped.
  /// A new call stops the sound already playing.
  Future<void> play(String filePath) async {
    await stop();
    final player = _player ??= AudioPlayer();
    final done = _done = Completer<void>();
    _playing.add(true);
    final sub = player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed && !done.isCompleted) done.complete();
    });
    try {
      // The libmpv backend never answers for a file it cannot open.
      await player.setFilePath(filePath).timeout(openTimeout);
      // A start the platform refuses (a browser without a tap) ends the
      // alert at once, instead of holding recitation for [maxLength].
      unawaited(
        player.play().catchError((Object _) {
          if (!done.isCompleted) done.complete();
        }),
      );
      await done.future.timeout(maxLength, onTimeout: () {});
    } on PlayerInterruptedException {
      // superseded by a newer alert
    } catch (e) {
      debugPrint('Could not play alert $filePath: $e');
    } finally {
      await sub.cancel();
      if (identical(_done, done)) {
        _done = null;
        await player.stop().catchError((Object _) {});
        _playing.add(false);
      }
    }
  }

  /// Stops the alert sound, if one is playing.
  Future<void> stop() async {
    final done = _done;
    if (done == null) return;
    _done = null;
    await _player?.stop().catchError((Object _) {});
    if (!done.isCompleted) done.complete();
    _playing.add(false);
  }

  Future<void> dispose() async {
    await stop();
    await _player?.dispose();
    await _playing.close();
  }
}

/// The alert-sound player (created lazily: no native player exists until the
/// first alert sounds). Use [AudioPlayerService] from feature code.
final alertPlayerProvider = Provider<AlertPlayer>((ref) {
  final player = AlertPlayer();
  ref.onDispose(player.dispose);
  return player;
});
