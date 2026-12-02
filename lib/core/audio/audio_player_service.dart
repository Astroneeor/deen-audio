import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/track.dart';
import 'alert_player.dart';
import 'audio_handler.dart';
import 'media_mapping.dart';
import 'queue_manager.dart';

/// Central audio engine. The ONLY public interface for playback in the app.
/// UI code interacts exclusively with this service via Riverpod providers;
/// nothing outside core/audio/ touches just_audio or DeenAudioHandler directly.
class AudioPlayerService {
  AudioPlayerService(this._handler, [this._alerts]);

  final DeenAudioHandler _handler;
  final AlertPlayer? _alerts;

  /// Volume / speed steps of the keyboard shortcuts and menus.
  static const volumeStep = 0.05, speedStep = 0.05;

  /// Where held arrow keys are heading; see [seekBy].
  Duration? _pendingSeek;
  Timer? _pendingReset;
  double? _volumeBeforeMute;

  // ── Streams ───────────────────────────────────────────────────────────────

  /// OS-level playback state (playing, paused, buffering…).
  Stream<PlaybackState> get playbackStateStream => _handler.playbackState;

  /// Currently playing track metadata (title, artist, duration).
  Stream<MediaItem?> get currentTrackStream => _handler.mediaItem;

  /// Position within the current track, updated ~every 200 ms.
  Stream<Duration> get positionStream => _handler.positionStream;

  /// Total duration of the loaded track (null while loading).
  Stream<Duration?> get durationStream => _handler.durationStream;

  /// The user's volume level (0.0–1.0).
  Stream<double> get volumeStream => _handler.volumeStream;

  /// Playback speed (0.5–2.0).
  Stream<double> get speedStream => _handler.speedStream;

  /// Queue state: list, index, shuffle flag, repeat mode.
  Stream<QueueState> get queueStateStream => _handler.queueManager.stream;

  /// The queue right now.
  QueueState get queueState => _handler.queueManager.state;

  Duration get position => _handler.position;
  Duration? get duration => _handler.duration;
  bool get playing => _handler.playing;
  double get volume => _handler.volume;
  double get speed => _handler.speed;

  // ── Playback controls ─────────────────────────────────────────────────────

  Future<void> playTrack(Track track) => _handler.playTrack(track);

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) =>
      _handler.playQueue(tracks, startIndex: startIndex);

  /// Plays the queue's track at [index].
  Future<void> skipToIndex(int index) => _handler.skipToQueueItem(index);

  /// Appends [track] to the queue (starts it if nothing is queued).
  Future<void> addToQueue(Track track) => _handler.addToQueue(track);

  /// Queues [track] right after the current one without interrupting
  /// playback (starts it if nothing is queued).
  Future<void> playNext(Track track) => _handler.playNext(track);

  /// Removes the queue entry at [index] (never the current track).
  Future<void> removeFromQueue(int index) => _handler.removeFromQueue(index);

  /// Moves the queue entry at [from] to [to].
  Future<void> moveInQueue(int from, int to) => _handler.moveInQueue(from, to);

  /// Called once each track starts playing, with its duration; feature code
  /// uses it for play history (set by `playbackHistoryProvider`).
  set onTrackStarted(void Function(Track track, Duration? duration)? f) =>
      _handler.onTrackStarted = f;

  Future<void> pause() => _handler.pause();
  Future<void> resume() => _handler.play();
  Future<void> togglePlay() => playing ? pause() : resume();
  Future<void> stop() => _handler.stop();
  Future<void> skipNext() => _handler.skipToNext();
  Future<void> skipPrevious() => _handler.skipToPrevious();

  Future<void> seek(Duration position) {
    _clearPendingSeek();
    return _handler.seek(position);
  }

  /// Seeks by [delta] from where the last [seekBy] was heading, not from the
  /// reported position, which lags behind a seek: held arrow keys then move
  /// steadily. Clamped to the track.
  Future<void> seekBy(Duration delta) {
    var target = (_pendingSeek ?? position) + delta;
    final end = duration;
    if (target.isNegative) target = Duration.zero;
    if (end != null && end > Duration.zero && target > end) target = end;
    _pendingSeek = target;
    _pendingReset?.cancel();
    _pendingReset = Timer(const Duration(milliseconds: 800), () {
      _pendingSeek = null;
    });
    return _handler.seek(target);
  }

  void _clearPendingSeek() {
    _pendingReset?.cancel();
    _pendingSeek = null;
  }

  // ── Queue / volume / speed ────────────────────────────────────────────────

  /// Converts our [RepeatMode] → [AudioServiceRepeatMode] so the OS media
  /// controls stay in sync (Linux MPRIS repeat indicator, etc.).
  Future<void> setRepeatMode(RepeatMode mode) =>
      _handler.setRepeatMode(switch (mode) {
        RepeatMode.none => AudioServiceRepeatMode.none,
        RepeatMode.one => AudioServiceRepeatMode.one,
        RepeatMode.all => AudioServiceRepeatMode.all,
      });

  /// Off → all → one → off.
  Future<void> cycleRepeat() => setRepeatMode(switch (queueState.repeatMode) {
    RepeatMode.none => RepeatMode.all,
    RepeatMode.all => RepeatMode.one,
    RepeatMode.one => RepeatMode.none,
  });

  Future<void> setShuffleEnabled(bool enabled) => _handler.setShuffleMode(
    enabled ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
  );

  Future<void> toggleShuffle() => setShuffleEnabled(!queueState.shuffleEnabled);

  Future<void> setVolume(double volume) {
    if (volume > 0) _volumeBeforeMute = null;
    return _handler.setVolume(volume);
  }

  Future<void> changeVolumeBy(double delta) => setVolume(volume + delta);

  /// Mutes, or puts the volume from before the mute back.
  Future<void> toggleMute() {
    if (volume > 0) {
      final before = volume;
      return _handler.setVolume(0).then((_) => _volumeBeforeMute = before);
    }
    return setVolume(_volumeBeforeMute ?? 0.7);
  }

  /// Fades the output without changing the user's volume (sleep timer).
  Future<void> setFadeLevel(double level) => _handler.setFadeLevel(level);

  /// Sets the speed (0.5–2.0×, 0.05 steps; pitch is kept).
  Future<void> setSpeed(double speed) => _handler.setSpeed(speed);

  Future<void> changeSpeedBy(double delta) =>
      setSpeed(normalizeSpeed(speed + delta));

  // ── Alert sounds (athan, prayer chime) ────────────────────────────────────

  /// Whether the listening queue is playing right now.
  bool get isPlaying => playing;

  /// Plays an alert sound on its own player, leaving the queue as it is.
  /// Completes when the sound ends or [stopAlert] is called.
  Future<void> playAlert(String filePath) async => _alerts?.play(filePath);

  Future<void> stopAlert() async => _alerts?.stop();

  /// True while an alert sound is playing.
  Stream<bool> get alertPlayingStream =>
      _alerts?.playingStream ?? Stream.value(false);
}

// ── Riverpod providers ────────────────────────────────────────────────────────

/// The raw audio handler. Overridden in ProviderScope at startup (main.dart
/// builds it before runApp). Never access this directly from feature code.
final audioHandlerProvider = Provider<DeenAudioHandler>((ref) {
  throw UnimplementedError(
    'audioHandlerProvider must be overridden at startup',
  );
});

/// The app's audio API. Use this from all feature code and widgets.
final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  return AudioPlayerService(
    ref.watch(audioHandlerProvider),
    ref.watch(alertPlayerProvider),
  );
});

/// Current OS-level playback state.
final playbackStateProvider = StreamProvider<PlaybackState>((ref) {
  return ref.watch(audioPlayerServiceProvider).playbackStateStream;
});

/// Metadata of the currently loaded track.
final currentTrackProvider = StreamProvider<MediaItem?>((ref) {
  return ref.watch(audioPlayerServiceProvider).currentTrackStream;
});

/// Position within the current track.
final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioPlayerServiceProvider).positionStream;
});

/// Duration of the current track (null until loaded).
final durationProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioPlayerServiceProvider).durationStream;
});

/// Volume level (0.0–1.0).
final volumeProvider = StreamProvider<double>((ref) {
  return ref.watch(audioPlayerServiceProvider).volumeStream;
});

/// Playback speed (0.5–2.0).
final speedProvider = StreamProvider<double>((ref) {
  return ref.watch(audioPlayerServiceProvider).speedStream;
});

/// Live queue state: track list, current index, shuffle, repeat.
final queueStateProvider = StreamProvider<QueueState>((ref) {
  return ref.watch(audioPlayerServiceProvider).queueStateStream;
});
