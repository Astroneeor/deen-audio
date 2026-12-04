import 'package:audio_service/audio_service.dart';

import '../models/track.dart';
import 'engine_playlist.dart';
import 'handler_core.dart';
import 'media_mapping.dart';
import 'track_location.dart';

export 'just_audio_engine.dart' show initAudioBackend;

/// Bridges the player with audio_service, enabling OS media controls:
/// Linux MPRIS, Windows SMTC, macOS Media Center.
///
/// [AudioPlayerService] is the public API. The whole queue is loaded into
/// the engine as one gapless playlist in [QueueManager]'s order (see
/// [EnginePlaylist]): skipping is a seek to another index, and the queue is
/// only re-sent when it is replaced or shuffled; edits go in place.
class DeenAudioHandler extends HandlerCore {
  DeenAudioHandler({super.engine});

  /// Where a track starts when the user starts it; see [EnginePlaylist].
  set resumeFor(Duration? Function(Track track)? lookup) =>
      playlist.resumeFor = lookup;

  /// Called once per track when it starts playing, with its duration
  /// (play history); see [EnginePlaylist.started].
  set onTrackStarted(void Function(Track track, Duration? duration)? f) =>
      playlist.started.onTrackStarted = f;

  // ── Public API (called by AudioPlayerService) ─────────────────────────────

  Future<void> playTrack(Track track) => playQueue([track]);

  Future<void> playQueue(List<Track> tracks, {int startIndex = 0}) async {
    holds.release();
    queueManager.setQueue(tracks, startIndex: startIndex);
    final start = playlist.resumeOf(current);
    await playlist.load(play: true, position: start);
  }

  /// Puts a saved session back, paused at [position], so one press resumes.
  /// A track that would be streamed is not opened until that press: nothing
  /// reaches the network at launch.
  Future<void> restoreSession(
    List<Track> original, {
    List<int>? order,
    int index = 0,
    Duration position = Duration.zero,
  }) async {
    if (original.isEmpty) return;
    holds.release();
    queueManager.restore(original, order: order, index: index);
    if (isRemoteAudio(current!.filePath)) return playlist.defer(position);
    await playlist.load(play: false, position: position);
  }

  /// Appends [track] to the queue without interrupting playback.
  Future<void> addToQueue(Track track) async {
    if (queueManager.state.queue.isEmpty) return playQueue([track]);
    queueManager.addTrack(track);
    await playlist.append(track);
  }

  /// Queues [track] right after the current one, without interrupting
  /// playback (starts it if nothing is queued).
  Future<void> playNext(Track track) async {
    if (queueManager.state.queue.isEmpty) return playQueue([track]);
    await playlist.insertNext(track);
  }

  /// Queue panel edits, made in place: remove the entry at [index] (never
  /// the current track), or move the entry at [from] to [to].
  Future<void> removeFromQueue(int index) => playlist.removeAt(index);
  Future<void> moveInQueue(int from, int to) => playlist.move(from, to);

  /// Sets the user's volume (0.0–1.0).
  Future<void> setVolume(double volume) => mixer.setVolume(volume);

  /// Scales the volume by [level] without changing the user's volume: the
  /// sleep timer's fade-out.
  Future<void> setFadeLevel(double level) => mixer.setFade(level);

  @override
  Future<void> setSpeed(double speed) {
    final s = normalizeSpeed(speed);
    // Shown at once; the engine confirms it when it has applied it.
    playbackState.add(playbackState.value.copyWith(speed: s));
    return engine.setSpeed(s);
  }

  // ── Shuffle / repeat (also called by the OS media controls) ──────────────

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled == queueManager.state.shuffleEnabled) return;
    queueManager.setShuffleEnabled(enabled);
    await playlist.reloadInPlace();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final mode = repeatModeFrom(repeatMode);
    queueManager.setRepeatMode(mode);
    republish();
    await engine.setLoop(engineLoopFor(mode));
  }

  // ── Transport ─────────────────────────────────────────────────────────────
  // play, pause, stop and the skips are also what the OS media keys call.
  // Each ends a hold (see [PlaybackHolds]): a pause made on purpose stays.

  @override
  Future<void> play() async {
    final gapStart = holds.release();
    if (gapStart != null) await engine.seek(gapStart);
    final idle = !playlist.loaded && !playlist.loadInFlight;
    if (idle && current != null) {
      await playlist.load(
        play: true,
        position: playlist.takeDeferred() ?? engine.position,
      );
    } else {
      clearError();
      if (playlist.loadInFlight) playlist.playWhenLoaded = true;
      await engine.play();
      playlist.started.started(current);
    }
  }

  @override
  Future<void> pause() async {
    final gapStart = holds.release();
    // Also for a track that is still opening: it must not start by itself.
    playlist.playWhenLoaded = false;
    await engine.pause();
    if (gapStart != null) await engine.seek(gapStart);
  }

  /// Pauses for an alert sound (the athan). [resumeAfterAlert] starts
  /// playback again only if nothing else paused, played or changed the
  /// queue in between.
  Future<void> pauseForAlert() {
    final paused = pause();
    holds.holdForAlert();
    return paused;
  }

  /// Resumes after [pauseForAlert]; false (and nothing happens) when the
  /// user, the OS media keys or the sleep timer took over meanwhile.
  Future<bool> resumeAfterAlert() async {
    if (!holds.alert) return false;
    await play();
    return true;
  }

  /// Pauses for the silence between two repeats of a loop that carries on
  /// from [resumeAt]. Until [resumeFromGap], any play or pause from
  /// elsewhere ends the gap and puts playback at [resumeAt].
  Future<void> pauseForGap(Duration resumeAt) {
    holds.release();
    holds.holdForGap(resumeAt);
    return engine.pause();
  }

  /// Ends the gap of [pauseForGap] by playing on; false (and nothing
  /// happens) when something else already ended it.
  Future<bool> resumeFromGap() async {
    if (!holds.inGap) return false;
    await play();
    return true;
  }

  /// Forgets an open gap, leaving playback paused where it is.
  void cancelGap() {
    if (holds.inGap) holds.release();
  }

  @override
  Future<void> seek(Duration position) => engine.seek(position);

  @override
  Future<void> skipToNext() async {
    final idx = queueManager.next();
    if (idx == null) return;
    holds.release();
    await playlist.jumpTo(idx);
  }

  @override
  Future<void> skipToPrevious() async {
    holds.release();
    // Restart the current track if more than 3 s in; otherwise go back.
    if (engine.position.inSeconds > 3) {
      await engine.seek(Duration.zero);
    } else {
      final idx = queueManager.previous();
      if (idx != null) await playlist.jumpTo(idx);
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= queueManager.state.queue.length) return;
    holds.release();
    queueManager.jumpTo(index);
    await playlist.jumpTo(index);
  }

  @override
  Future<void> stop() async {
    holds.release();
    // Unloaded first: the engine going idle is then not taken for a failure.
    playlist.unload();
    await engine.stop();
    await super.stop();
  }
}
