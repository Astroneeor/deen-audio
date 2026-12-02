import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';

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
  });

  final AudioEngine _engine;
  final QueueManager _queue;

  /// The current track or the queue changed: republish them.
  final VoidCallback onCurrentChanged;

  /// The current file could not be opened.
  final VoidCallback onError;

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

  Duration? resumeOf(Track? t) => t == null ? null : resumeFor?.call(t);

  /// Loads the whole queue, positioned at its current track. Returns false
  /// when there is nothing to load, a newer load superseded this one, or the
  /// file could not be opened.
  Future<bool> load({required bool play, Duration? position}) async {
    final q = _queue.state;
    if (q.currentTrack == null) return false;
    final gen = ++_gen;
    loadInFlight = true;
    onCurrentChanged();
    try {
      final ok = await _engine.load(
        [for (final t in q.queue) t.filePath],
        index: q.currentIndex,
        position: position,
      );
      if (gen != _gen) return false;
      loadInFlight = false;
      if (!ok) return false;
      loaded = true;
      if (play) {
        await _engine.play();
        started.started(_queue.state.currentTrack);
      }
      return true;
    } catch (e) {
      // EngineLoadException, or no audio backend at all (libmpv missing).
      if (gen != _gen) return false;
      debugPrint('Could not load ${q.currentTrack?.filePath}: $e');
      loaded = false;
      loadInFlight = false;
      onError();
      return false;
    }
  }

  /// Plays the queue's track at [index] (already made current), from its
  /// resume position.
  Future<void> jumpTo(int index) async {
    onCurrentChanged();
    final start = resumeOf(_queue.state.currentTrack) ?? Duration.zero;
    if (!loaded) {
      await load(play: true, position: start);
      return;
    }
    await _engine.seek(start, index: index);
    await _engine.play();
    started.started(_queue.state.currentTrack);
  }

  /// Nothing is loaded any more (stopped).
  void unload() {
    loaded = false;
    started.reset();
  }

  /// Re-sends the queue after its order changed, keeping the current track,
  /// its position and whether it was playing.
  Future<void> reloadInPlace() async {
    onCurrentChanged();
    if (!loaded) return;
    await load(play: _engine.playing, position: _engine.position);
  }

  /// Appends [track] (already added to the queue) to the loaded playlist.
  Future<void> append(Track track) async {
    onCurrentChanged();
    if (loaded) await _engine.append(track.filePath);
  }

  /// Queues [track] right after the current one, in the queue and in the
  /// loaded playlist, without interrupting playback.
  Future<void> insertNext(Track track) async {
    _queue.insertNext(track);
    onCurrentChanged();
    if (loaded) {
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
    if (loaded) await _engine.removeAt(index);
  }

  /// Moves the queue entry at [from] to [to] in the queue and the loaded
  /// playlist; the current track keeps playing.
  Future<void> move(int from, int to) async {
    final n = _queue.state.queue.length;
    if (from == to || from < 0 || from >= n || to < 0 || to >= n) return;
    _queue.move(from, to);
    onCurrentChanged();
    if (loaded) await _engine.move(from, to);
  }

  /// The engine moved on by itself (gapless advance, loop): follow it.
  void onEngineIndex(int? index) {
    if (loadInFlight || index == null) return;
    final q = _queue.state;
    if (index == q.currentIndex || index < 0 || index >= q.queue.length) {
      return;
    }
    _queue.jumpTo(index);
    onCurrentChanged();
    if (_engine.playing) started.started(_queue.state.currentTrack);
  }
}

/// The user's volume and a fade level on top of it (the sleep timer's
/// fade-out), so fading never changes the saved volume.
class VolumeMixer {
  VolumeMixer(this._apply);

  final Future<void> Function(double engineVolume) _apply;
  final _user = BehaviorSubject<double>.seeded(1.0);
  double _fade = 1.0;

  Stream<double> get stream => _user.stream;
  double get volume => _user.value;
  double get fade => _fade;

  Future<void> setVolume(double v) {
    _user.add(v.clamp(0.0, 1.0));
    return _apply(_user.value * _fade);
  }

  Future<void> setFade(double level) {
    _fade = level.clamp(0.0, 1.0);
    return _apply(_user.value * _fade);
  }

  Future<void> dispose() => _user.close();
}
