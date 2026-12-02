import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:rxdart/rxdart.dart';

import 'audio_engine.dart';
import 'track_source.dart';

/// Registers the libmpv (media_kit) implementation of just_audio on Linux and
/// Windows, where just_audio ships no backend of its own. A no-op on macOS,
/// which keeps just_audio's native AVPlayer backend.
///
/// Must run before the first [JustAudioEngine] is constructed. Returns false
/// if libmpv could not be loaded — the app still starts, but playback will not
/// work until it is installed (Ubuntu: `sudo apt install libmpv2`).
bool initAudioBackend() {
  try {
    JustAudioMediaKit.title = 'Deen Audio';
    // mpv's own speed control keeps the pitch (audio-pitch-correction);
    // the pitch-shift mode would swap that for plain scaletempo.
    JustAudioMediaKit.pitch = false;
    // Opens the next playlist entry ahead of time, so a queue of surahs
    // plays without a gap between files.
    JustAudioMediaKit.prefetchPlaylist = true;
    JustAudioMediaKit.ensureInitialized();
    return true;
  } catch (e) {
    debugPrint('Audio backend unavailable: $e');
    return false;
  }
}

/// [AudioEngine] backed by just_audio. A queue is loaded as one
/// [ConcatenatingAudioSource], so moving between tracks is a seek within the
/// playlist (gapless) instead of a fresh load.
class JustAudioEngine implements AudioEngine {
  final _player = AudioPlayer();
  ConcatenatingAudioSource? _playlist;

  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<double> get volumeStream => _player.volumeStream;
  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  @override
  Stream<EngineSnapshot> get snapshotStream => Rx.merge<Object?>([
    _player.playbackEventStream,
    _player.playingStream,
    _player.speedStream,
  ]).map((_) => _snapshot());

  EngineSnapshot _snapshot() => EngineSnapshot(
    playing: _player.playing,
    processing: processing,
    position: _player.position,
    bufferedPosition: _player.bufferedPosition,
    speed: _player.speed,
  );

  @override
  Duration get position => _player.position;
  @override
  Duration? get duration => _player.duration;
  @override
  bool get playing => _player.playing;
  @override
  int? get currentIndex => _player.currentIndex;
  @override
  double get volume => _player.volume;
  @override
  double get speed => _player.speed;
  @override
  Duration get bufferedPosition => _player.bufferedPosition;

  @override
  EngineProcessing get processing => switch (_player.processingState) {
    ProcessingState.idle => EngineProcessing.idle,
    ProcessingState.loading => EngineProcessing.loading,
    ProcessingState.buffering => EngineProcessing.buffering,
    ProcessingState.ready => EngineProcessing.ready,
    ProcessingState.completed => EngineProcessing.completed,
  };

  @override
  Future<bool> load(
    List<String> paths, {
    int index = 0,
    Duration? position,
  }) async {
    final children = [
      for (final p in paths) await LocalTrackSource(p).toAudioSource(),
    ];
    final playlist = ConcatenatingAudioSource(children: children);
    _playlist = playlist;
    try {
      await _player.setAudioSource(
        playlist,
        initialIndex: index,
        initialPosition: position,
      );
      return true;
    } on PlayerInterruptedException {
      return false;
    } on PlayerException catch (e) {
      throw EngineLoadException(e.message);
    }
  }

  @override
  Future<void> append(String path) async {
    await _playlist?.add(await LocalTrackSource(path).toAudioSource());
  }

  @override
  Future<void> insert(int index, String path) async {
    await _playlist?.insert(
      index,
      await LocalTrackSource(path).toAudioSource(),
    );
  }

  @override
  Future<void> removeAt(int index) async => _playlist?.removeAt(index);

  @override
  Future<void> move(int from, int to) async => _playlist?.move(from, to);

  /// just_audio's play() completes only when playback stops; callers here
  /// just want it started.
  @override
  Future<void> play() async {
    unawaited(
      _player.play().catchError((Object e) => debugPrint('play failed: $e')),
    );
  }

  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> seek(Duration position, {int? index}) =>
      _player.seek(position, index: index);
  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume(volume.clamp(0.0, 1.0));
  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setLoop(EngineLoop loop) => _player.setLoopMode(switch (loop) {
    EngineLoop.off => LoopMode.off,
    EngineLoop.one => LoopMode.one,
    EngineLoop.all => LoopMode.all,
  });

  @override
  Future<void> dispose() => _player.dispose();
}
