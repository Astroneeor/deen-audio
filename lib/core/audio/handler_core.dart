import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

import '../models/track.dart';
import 'audio_engine.dart';
import 'engine_playlist.dart';
import 'just_audio_engine.dart';
import 'media_mapping.dart';
import 'playback_error.dart';
import 'playback_holds.dart';
import 'queue_manager.dart';
import 'volume_mixer.dart';

/// The wiring under [DeenAudioHandler]: the engine, the queue, what is
/// published to the OS media controls, and what happens when the engine
/// finishes, fails or refuses. The transport and queue API is in
/// `audio_handler.dart`.
abstract class HandlerCore extends BaseAudioHandler with SeekHandler {
  HandlerCore({AudioEngine? engine}) : engine = engine ?? JustAudioEngine() {
    playlist = EnginePlaylist(
      this.engine,
      queueManager,
      onCurrentChanged: _publishCurrent,
      onError: _onLoadError,
      onLoaded: clearError,
    );
    mixer = VolumeMixer(this.engine.setVolume);
    this.engine.snapshotStream.listen(
      _onSnapshot,
      onError: (Object e, StackTrace st) => _onBrokeOff(),
    );
    this.engine.playFailures.listen(_onPlayRefused);
    this.engine.currentIndexStream.listen(playlist.onEngineIndex);
    // Scanned tracks carry no duration; publish the real one once known so
    // OS media controls can show progress.
    this.engine.durationStream.listen((d) {
      playlist.started.measured(current, d);
      final item = mediaItem.value;
      if (d != null && item != null && item.duration != d) {
        mediaItem.add(item.copyWith(duration: d));
      }
    });
  }

  @protected
  final AudioEngine engine;
  final queueManager = QueueManager();
  @protected
  late final EnginePlaylist playlist;
  @protected
  late final VolumeMixer mixer;
  @protected
  final holds = PlaybackHolds();
  final _error = BehaviorSubject<PlaybackError?>.seeded(null);
  bool _completing = false;

  @protected
  Track? get current => queueManager.state.currentTrack;

  // ── State exposed to AudioPlayerService (no player types leak out) ──────

  Stream<Duration> get positionStream => engine.positionStream;
  Stream<Duration?> get durationStream => engine.durationStream;

  /// The user's volume (a sleep-timer fade does not show here).
  Stream<double> get volumeStream => mixer.stream;
  Stream<double> get speedStream =>
      playbackState.map((s) => s.speed).distinct();
  Duration get position => engine.position;
  Duration? get duration => engine.duration;

  /// Where a press of play carries on: the place a session put back
  /// without being opened is waiting at, otherwise [position].
  Duration get resumePosition => playlist.deferred ?? engine.position;
  double get volume => mixer.volume;
  double get speed => engine.speed;
  bool get playing => engine.playing;

  /// Whether the engine has the queue open, so [position] is the real one
  /// (false while a file is still opening, failed to open, or was put back
  /// without being opened).
  bool get positionKnown => playlist.loaded && !playlist.loadInFlight;

  /// Why there is no sound, or null. See [PlaybackError].
  Stream<PlaybackError?> get errorStream => _error.stream.distinct();
  PlaybackError? get error => _error.value;

  /// True in the silence between two repeats of a hifz loop.
  bool get inGap => holds.inGap;

  /// Forgets the last playback error (something is playable again).
  @protected
  void clearError() {
    if (_error.value != null) _error.add(null);
  }

  // ── Engine events ────────────────────────────────────────────────────────

  void _onSnapshot(EngineSnapshot s) {
    playbackState.add(playbackStateFor(s, queueManager.state));
    if (playlist.loadInFlight) return;
    if (s.processing == EngineProcessing.completed) {
      _onCompleted();
    } else if (s.processing == EngineProcessing.idle &&
        s.playing &&
        playlist.loaded) {
      _onBrokeOff();
    }
  }

  /// The engine reached the end of the playlist with no loop.
  Future<void> _onCompleted() async {
    if (_completing) return;
    _completing = true;
    try {
      final idx = queueManager.onTrackCompleted();
      if (idx != null) {
        await playlist.jumpTo(idx);
      } else {
        // Queue finished: nothing is loaded any more, so say so. Otherwise
        // the player bar keeps offering controls for a track that is gone.
        queueManager.clear();
        await stop();
        mediaItem.add(null);
        queue.add(const []);
      }
    } finally {
      _completing = false;
    }
  }

  /// The engine dropped what it was playing (connection lost, file gone)
  /// while still claiming to play: say paused, and keep the place so the
  /// next play picks up from it.
  Future<void> _onBrokeOff() async {
    if (!playlist.loaded || playlist.loadInFlight) return;
    final track = current;
    final at = engine.position;
    playlist.unload();
    holds.release();
    await engine.pause().catchError((Object _) {});
    playlist.defer(at);
    _fail(PlaybackError.forBreak(track));
  }

  void _onLoadError(Track? track, Object error) =>
      _fail(PlaybackError.forLoad(track, error));

  /// The platform would not start playback; the engine is paused again.
  void _onPlayRefused(Object error) {
    holds.release();
    _fail(PlaybackError(PlaybackErrorKind.refused, title: current?.title));
  }

  void _fail(PlaybackError error) {
    _error.add(error);
    playbackState.add(
      playbackStateFor(
        snapshotOf(engine),
        queueManager.state,
      ).copyWith(processingState: AudioProcessingState.error),
    );
  }

  // ── Publishing ───────────────────────────────────────────────────────────

  void _publishCurrent() {
    final t = current;
    final item = t == null ? null : mediaItemFor(t);
    if (mediaItem.value?.id != item?.id) mediaItem.add(item);
    queue.add(queueManager.state.queue.map(mediaItemFor).toList());
    republish();
  }

  @protected
  void republish() => playbackState.add(
    playbackStateFor(snapshotOf(engine), queueManager.state),
  );

  Future<void> dispose() async {
    queueManager.dispose();
    await _error.close();
    await mixer.dispose();
    await engine.dispose();
  }
}
