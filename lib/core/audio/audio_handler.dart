import 'package:audio_service/audio_service.dart';

import '../models/track.dart';
import 'audio_engine.dart';
import 'engine_playlist.dart';
import 'just_audio_engine.dart';
import 'media_mapping.dart';
import 'queue_manager.dart';

export 'just_audio_engine.dart' show initAudioBackend;

/// Bridges the player with audio_service, enabling OS media controls:
/// Linux MPRIS, Windows SMTC, macOS Media Center.
///
/// [AudioPlayerService] is the public API. The whole queue is loaded into
/// the engine as one gapless playlist in [QueueManager]'s order (see
/// [EnginePlaylist]): skipping is a seek to another index, and the queue is
/// only re-sent when it is replaced or shuffled; edits go in place.
class DeenAudioHandler extends BaseAudioHandler with SeekHandler {
  DeenAudioHandler({AudioEngine? engine})
    : _engine = engine ?? JustAudioEngine() {
    _playlist = EnginePlaylist(
      _engine,
      _queue,
      onCurrentChanged: _publishCurrent,
      onError: _publishError,
    );
    _volume = VolumeMixer(_engine.setVolume);
    _engine.snapshotStream.listen(
      _onSnapshot,
      onError: (Object e, StackTrace st) => _publishError(),
    );
    _engine.currentIndexStream.listen(_playlist.onEngineIndex);
    // Scanned tracks carry no duration; publish the real one once known so
    // OS media controls can show progress.
    _engine.durationStream.listen((d) {
      _playlist.started.measured(_queue.state.currentTrack, d);
      final item = mediaItem.value;
      if (d != null && item != null && item.duration != d) {
        mediaItem.add(item.copyWith(duration: d));
      }
    });
  }

  final AudioEngine _engine;
  final _queue = QueueManager();
  late final EnginePlaylist _playlist;
  late final VolumeMixer _volume;
  bool _completing = false;

  // ── State exposed to AudioPlayerService (no player types leak out) ──────

  Stream<Duration> get positionStream => _engine.positionStream;
  Stream<Duration?> get durationStream => _engine.durationStream;

  /// The user's volume (a sleep-timer fade does not show here).
  Stream<double> get volumeStream => _volume.stream;
  Stream<double> get speedStream =>
      playbackState.map((s) => s.speed).distinct();
  QueueManager get queueManager => _queue;
  Duration get position => _engine.position;
  Duration? get duration => _engine.duration;
  double get volume => _volume.volume;
  double get speed => _engine.speed;
  bool get playing => _engine.playing;

  /// Where a track starts when the user starts it; see [EnginePlaylist].
  set resumeFor(Duration? Function(Track track)? lookup) =>
      _playlist.resumeFor = lookup;

  /// Called once per track when it starts playing, with its duration
  /// (play history); see [EnginePlaylist.started].
  set onTrackStarted(void Function(Track track, Duration? duration)? f) =>
      _playlist.started.onTrackStarted = f;

  // ── Public API (called by AudioPlayerService) ─────────────────────────────

  Future<void> playTrack(Track track) => playQueue([track]);

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    _queue.setQueue(tracks, startIndex: startIndex);
    final start = _playlist.resumeOf(_queue.state.currentTrack);
    await _playlist.load(play: true, position: start);
  }

  /// Puts a saved session back, paused at [position], so one press resumes.
  Future<void> restoreSession(
    List<Track> original, {
    List<int>? order,
    int index = 0,
    Duration position = Duration.zero,
  }) async {
    if (original.isEmpty) return;
    _queue.restore(original, order: order, index: index);
    await _playlist.load(play: false, position: position);
  }

  /// Appends [track] to the queue without interrupting playback.
  Future<void> addToQueue(Track track) async {
    if (_queue.state.queue.isEmpty) return playQueue([track]);
    _queue.addTrack(track);
    await _playlist.append(track);
  }

  /// Queues [track] right after the current one, without interrupting
  /// playback (starts it if nothing is queued).
  Future<void> playNext(Track track) async {
    if (_queue.state.queue.isEmpty) return playQueue([track]);
    await _playlist.insertNext(track);
  }

  /// Queue panel edits, made in place: remove the entry at [index] (never
  /// the current track), or move the entry at [from] to [to].
  Future<void> removeFromQueue(int index) => _playlist.removeAt(index);
  Future<void> moveInQueue(int from, int to) => _playlist.move(from, to);

  /// Sets the user's volume (0.0–1.0).
  Future<void> setVolume(double volume) => _volume.setVolume(volume);

  /// Scales the volume by [level] without changing the user's volume: the
  /// sleep timer's fade-out.
  Future<void> setFadeLevel(double level) => _volume.setFade(level);

  @override
  Future<void> setSpeed(double speed) {
    final s = normalizeSpeed(speed);
    // Shown at once; the engine confirms it when it has applied it.
    playbackState.add(playbackState.value.copyWith(speed: s));
    return _engine.setSpeed(s);
  }

  // ── Shuffle / repeat (also called by the OS media controls) ──────────────

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled == _queue.state.shuffleEnabled) return;
    _queue.setShuffleEnabled(enabled);
    await _playlist.reloadInPlace();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final mode = repeatModeFrom(repeatMode);
    _queue.setRepeatMode(mode);
    _republish();
    await _engine.setLoop(engineLoopFor(mode));
  }

  // ── Transport ─────────────────────────────────────────────────────────────

  @override
  Future<void> play() async {
    final idle = !_playlist.loaded && !_playlist.loadInFlight;
    if (idle && _queue.state.currentTrack != null) {
      await _playlist.load(play: true, position: _engine.position);
    } else {
      await _engine.play();
      _playlist.started.started(_queue.state.currentTrack);
    }
  }

  @override
  Future<void> pause() => _engine.pause();

  @override
  Future<void> seek(Duration position) => _engine.seek(position);

  @override
  Future<void> skipToNext() async {
    final idx = _queue.next();
    if (idx != null) await _playlist.jumpTo(idx);
  }

  @override
  Future<void> skipToPrevious() async {
    // Restart the current track if more than 3 s in; otherwise go back.
    if (_engine.position.inSeconds > 3) {
      await _engine.seek(Duration.zero);
    } else {
      final idx = _queue.previous();
      if (idx != null) await _playlist.jumpTo(idx);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.state.queue.length) return;
    _queue.jumpTo(index);
    await _playlist.jumpTo(index);
  }

  @override
  Future<void> stop() async {
    await _engine.stop();
    _playlist.unload();
    await super.stop();
  }

  // ── Internals ─────────────────────────────────────────────────────────────

  void _onSnapshot(EngineSnapshot s) {
    playbackState.add(playbackStateFor(s, _queue.state));
    if (s.processing == EngineProcessing.completed && !_playlist.loadInFlight) {
      _onCompleted();
    }
  }

  /// The engine reached the end of the playlist with no loop.
  Future<void> _onCompleted() async {
    if (_completing) return;
    _completing = true;
    try {
      final idx = _queue.onTrackCompleted();
      if (idx != null) {
        await _playlist.jumpTo(idx);
      } else {
        // Queue finished: nothing is loaded any more, so say so. Otherwise
        // the player bar keeps offering controls for a track that is gone.
        _queue.clear();
        await stop();
        mediaItem.add(null);
        queue.add(const []);
      }
    } finally {
      _completing = false;
    }
  }

  void _publishCurrent() {
    final t = _queue.state.currentTrack;
    final item = t == null ? null : mediaItemFor(t);
    if (mediaItem.value?.id != item?.id) mediaItem.add(item);
    queue.add(_queue.state.queue.map(mediaItemFor).toList());
    _republish();
  }

  void _republish() =>
      playbackState.add(playbackStateFor(snapshotOf(_engine), _queue.state));

  void _publishError() => playbackState.add(
    playbackState.value.copyWith(processingState: AudioProcessingState.error),
  );

  Future<void> dispose() async {
    _queue.dispose();
    await _volume.dispose();
    await _engine.dispose();
  }
}
