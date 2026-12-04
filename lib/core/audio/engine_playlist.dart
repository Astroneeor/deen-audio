import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/track.dart';
import 'audio_engine.dart';
import 'queue_manager.dart';
import 'track_start_reporter.dart';

/// Keeps the engine's gapless playlist in step with the [QueueManager]:
/// loads the queue in its played order, turns skips into seeks to an index,
/// and follows the engine when it advances by itself.
class EnginePlaylist {
  EnginePlaylist(
    this._engine,
    this._queue, {
    required this.onCurrentChanged,
    required this.onError,
    required this.onLoaded,
  });

  /// Longest a load may take before it counts as failed (a stream that
  /// never answers; a backend that never reports a file it cannot open).
  static const loadTimeout = Duration(seconds: 30);

  final AudioEngine _engine;
  final QueueManager _queue;

  /// The current track or the queue changed: republish them.
  final VoidCallback onCurrentChanged;

  /// [track] could not be opened ([error] says why). Nothing is loaded.
  final void Function(Track? track, Object error) onError;

  /// The queue was loaded into the engine: any earlier error is over.
  final VoidCallback onLoaded;

  /// Where a track should start when the user starts it (a saved resume
  /// position), or null for the beginning.
  Duration? Function(Track track)? resumeFor;

  /// Reports each track once when it starts playing (play history).
  final started = TrackStartReporter();

  /// True once the current queue is loaded into the engine.
  bool loaded = false;

  /// True while a load is running; engine index events are ignored then.
  bool loadInFlight = false;
  int _gen = 0;

  /// Whether the load that is running starts playback when it is done. A
  /// pause while a track is still opening (a slow stream) clears it.
  bool playWhenLoaded = false;

  /// The queue was edited while a load was running: the engine got the old
  /// one, so it is sent again once that load is done.
  bool _stale = false;
  Duration? _deferred;

  /// Whether queue edits can go straight to the engine's playlist.
  bool get _live {
    if (loadInFlight) _stale = true;
    return loaded && !loadInFlight;
  }

  Duration? resumeOf(Track? t) => t == null ? null : resumeFor?.call(t);

  /// Loads the whole queue, positioned at its current track. Returns false
  /// when there is nothing to load, a newer load superseded this one, or the
  /// file could not be opened (reported through [onError]).
  Future<bool> load({required bool play, Duration? position}) async {
    final q = _queue.state;
    if (q.currentTrack == null) return false;
    final gen = ++_gen;
    loadInFlight = true;
    playWhenLoaded = play;
    _stale = false;
    _deferred = null;
    onCurrentChanged();
    try {
      final ok = await _engine
          .load(
            [for (final t in q.queue) t.filePath],
            index: q.currentIndex,
            position: position,
          )
          .timeout(loadTimeout);
      if (gen != _gen) return false;
      loadInFlight = false;
      if (!ok) return false;
      if (_stale) return load(play: playWhenLoaded, position: position);
      loaded = true;
      onLoaded();
      // An index change during the load was ignored: catch up with where
      // the engine really is (it may have moved past a file it cannot open).
      onEngineIndex(_engine.currentIndex);
      if (playWhenLoaded) {
        await _engine.play();
        started.started(_queue.state.currentTrack);
      }
      return true;
    } catch (e) {
      // EngineLoadException, a timeout, or no audio backend at all.
      if (gen != _gen) return false;
      debugPrint('Could not load ${q.currentTrack?.filePath}: $e');
      loaded = false;
      loadInFlight = false;
      // Never left "playing" with nothing to hear; a load that timed out is
      // also cancelled.
      await _engine.pause().catchError((Object _) {});
      if (e is TimeoutException) unawaited(_engine.stop().catchError((_) {}));
      if (gen == _gen) onError(q.currentTrack, e);
      return false;
    }
  }

  /// Shows the queue without opening anything; the first play loads it at
  /// [position]. For a restored session whose track would be streamed:
  /// nothing touches the network until the user presses play.
  void defer(Duration position) {
    _deferred = position;
    onCurrentChanged();
  }

  /// Where a deferred session waits to start, or null when none does.
  Duration? get deferred => _deferred;

  /// Where the next load should start, when [defer] left one waiting.
  Duration? takeDeferred() {
    final d = _deferred;
    _deferred = null;
    return d;
  }

  /// Plays the queue's track at [index] (already made current), from its
  /// resume position. A resume position, or a load still running, means a
  /// fresh load: a seek to another index cannot carry a position on every
  /// backend, and a player that is still loading drops seeks.
  Future<void> jumpTo(int index) async {
    onCurrentChanged();
    final start = resumeOf(_queue.state.currentTrack) ?? Duration.zero;
    if (!loaded || loadInFlight || start > Duration.zero) {
      await load(play: true, position: start);
      return;
    }
    await _engine.seek(start, index: index);
    await _engine.play();
    started.started(_queue.state.currentTrack);
  }

  /// Nothing is loaded any more (stopped).
  void unload() {
    _gen++;
    loaded = false;
    loadInFlight = false;
    _deferred = null;
    started.reset();
  }

  /// Re-sends the queue after its order changed, keeping the current track,
  /// its position and whether it was playing.
  Future<void> reloadInPlace() async {
    onCurrentChanged();
    if (!_live) return;
    await load(play: _engine.playing, position: _engine.position);
  }

  /// Appends [track] (already added to the queue) to the loaded playlist.
  Future<void> append(Track track) async {
    onCurrentChanged();
    if (_live) await _engine.append(track.filePath);
  }

  /// Queues [track] right after the current one, in the queue and in the
  /// loaded playlist, without interrupting playback.
  Future<void> insertNext(Track track) async {
    _queue.insertNext(track);
    onCurrentChanged();
    if (_live) {
      await _engine.insert(_queue.state.currentIndex + 1, track.filePath);
    }
  }

  /// Removes the queue entry at [index] (never the current track) from the
  /// queue and the loaded playlist.
  Future<void> removeAt(int index) async {
    final q = _queue.state;
    if (index < 0 || index >= q.queue.length || index == q.currentIndex) {
      return;
    }
    _queue.removeAt(index);
    onCurrentChanged();
    if (_live) await _engine.removeAt(index);
  }

  /// Moves the queue entry at [from] to [to] in the queue and the loaded
  /// playlist; the current track keeps playing.
  Future<void> move(int from, int to) async {
    final n = _queue.state.queue.length;
    if (from == to || from < 0 || from >= n || to < 0 || to >= n) return;
    _queue.move(from, to);
    onCurrentChanged();
    if (_live) await _engine.move(from, to);
  }

  /// The engine moved on by itself (gapless advance, loop): follow it.
  void onEngineIndex(int? index) {
    if (loadInFlight || index == null) return;
    // An event from before a load that has since replaced the playlist.
    if (index != _engine.currentIndex) return;
    final q = _queue.state;
    if (index == q.currentIndex || index < 0 || index >= q.queue.length) {
      return;
    }
    _queue.jumpTo(index);
    onCurrentChanged();
    if (_engine.playing) started.started(_queue.state.currentTrack);
  }
}
