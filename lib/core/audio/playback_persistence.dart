import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../models/track.dart';
import 'audio_handler.dart';
import 'playback_store.dart';
import 'queue_manager.dart';
import 'track_codec.dart';
import 'track_location.dart';

/// Saves playback state as it changes and puts it back at launch: volume,
/// shuffle, repeat and speed; the last queue, paused where it was; and a
/// resume position for each long track (over [longTrack]).
class PlaybackPersistence {
  PlaybackPersistence(
    this._handler,
    this._store, {
    FutureOr<bool> Function(String path)? fileExists,
    String Function(String path)? relocate,
  }) : _stored = fileExists ?? ((_) => true),
       _relocate = relocate ?? ((p) => p);

  final DeenAudioHandler _handler;
  final PlaybackStore _store;

  /// Whether a saved track's file is still there. main.dart passes
  /// `FileStore.existsAt`, so this file needs no dart:io (it also runs on
  /// web); without one every saved track is kept.
  final FutureOr<bool> Function(String path) _stored;

  /// A streamed track is always there to try; a file must still exist.
  Future<bool> _exists(String location) async =>
      isRemoteAudio(location) || await _stored(location);

  /// Where a saved path that no longer exists may be now: the app's data
  /// folder moved after v0.1.0, and the session keeps absolute paths.
  final String Function(String path) _relocate;

  /// Tracks longer than this get a resume position.
  static const longTrack = Duration(minutes: 10);

  /// Positions this close to either end are not worth resuming.
  static const _edge = Duration(seconds: 15);

  final _subs = <StreamSubscription<Object?>>[];
  Timer? _ticker;
  Map<String, int> _resume = {};
  PlaybackPrefs _prefs = const PlaybackPrefs();
  ({int index, Duration position})? _savedPosition;

  /// Reads the saved preferences and resume positions and puts them on the
  /// handler. Awaited before the first frame, so nothing flickers; the
  /// handler takes the values at once and passes them to the player in the
  /// background (which may still be starting up).
  Future<void> applyPrefs() async {
    _prefs = await _store.loadPrefs();
    _resume = await _store.loadResume();
    _handler.resumeFor = _resumeFor;
    unawaited(
      Future.wait([
        _handler.setVolume(_prefs.volume),
        _handler.setSpeed(_prefs.speed),
        _handler.setShuffleMode(
          _prefs.shuffle
              ? AudioServiceShuffleMode.all
              : AudioServiceShuffleMode.none,
        ),
        _handler.setRepeatMode(switch (_prefs.repeat) {
          RepeatMode.none => AudioServiceRepeatMode.none,
          RepeatMode.one => AudioServiceRepeatMode.one,
          RepeatMode.all => AudioServiceRepeatMode.all,
        }),
      ]).catchError((Object e) {
        debugPrint('Could not apply playback preferences: $e');
        return const <void>[];
      }),
    );
  }

  /// Reads the last session. Tracks whose file is gone are dropped, unless
  /// the file is found where the data folder moved to.
  Future<SavedSession?> loadSession() async {
    final s = await _store.loadSession();
    if (s == null) return null;
    final kept = <Track>[];
    for (final t in s.tracks) {
      if (!await _exists(t.filePath)) {
        final moved = _relocate(t.filePath);
        if (moved == t.filePath || !await _exists(moved)) continue;
        t.filePath = moved;
      }
      kept.add(t);
    }
    if (kept.isEmpty) return null;
    if (kept.length == s.tracks.length) return s;
    // Some files are gone: keep the original order, on the same track
    // when it survived.
    final played = s.order == null
        ? s.tracks
        : [for (final i in s.order!) s.tracks[i]];
    final current = s.index < played.length ? played[s.index] : null;
    final at = kept.indexWhere((t) => identical(t, current));
    return SavedSession(
      tracks: kept,
      index: at < 0 ? 0 : at,
      position: at < 0 ? Duration.zero : s.position,
    );
  }

  /// Loads [session] paused (not awaited by startup: the player bar shows
  /// it at once, the audio file opens in the background).
  Future<void> restore(SavedSession session) => _handler.restoreSession(
    session.tracks,
    order: session.order,
    index: session.index,
    position: session.position,
  );

  /// Starts saving changes.
  void start() {
    final q = _handler.queueManager;
    _subs.addAll([
      q.stream.listen(_onQueue),
      _handler.volumeStream.distinct().skip(1).listen(_store.saveVolume),
      _handler.speedStream.distinct().skip(1).listen(_store.saveSpeed),
      _handler.playbackState
          .map((s) => s.playing)
          .distinct()
          .listen((playing) => playing ? null : flush()),
    ]);
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => flush());
  }

  QueueState? _prevQueue;

  void _onQueue(QueueState s) {
    final prev = _prevQueue;
    _prevQueue = s;
    if (prev == null) return;
    if (prev.shuffleEnabled != s.shuffleEnabled) {
      _store.saveShuffle(s.shuffleEnabled);
    }
    if (prev.repeatMode != s.repeatMode) _store.saveRepeat(s.repeatMode);
    if (!identical(prev.queue, s.queue)) {
      final q = _handler.queueManager;
      if (s.queue.isEmpty) {
        _store.clearSession();
      } else {
        _store.saveQueue(q.originalQueue, q.playedOrder);
      }
    }
    // Right after a track change the engine may still report the old
    // track's position and duration: save the new index only.
    flush(justChanged: !identical(prev.currentTrack, s.currentTrack));
  }

  /// Writes the current position and the long track's resume point. Runs
  /// every 5 s while open, so a track that plays into its last 15 s forgets
  /// its resume point (it was finished).
  Future<void> flush({bool justChanged = false}) async {
    final q = _handler.queueManager.state;
    final track = q.currentTrack;
    if (track == null) return;
    // Until the engine has the track open its position reads zero: writing
    // that would lose the place of a session that is still being put back
    // (or whose file would not open).
    if (!justChanged && !_handler.positionKnown) return;
    final pos = justChanged ? Duration.zero : _handler.position;
    final now = (index: q.currentIndex, position: pos);
    if (_savedPosition != now) {
      _savedPosition = now;
      await _store.savePosition(q.currentIndex, pos);
    }
    if (!justChanged) _updateResume(track, pos);
  }

  void _updateResume(Track track, Duration pos) {
    final d = _durationOf(track);
    if (d == null || d <= longTrack) return;
    final key = resumeKeyOf(track);
    final worth = pos > _edge && pos < d - _edge;
    final before = _resume[key];
    if (worth) {
      if (before != null && (before - pos.inMilliseconds).abs() < 1000) return;
      _resume.remove(key); // re-insert as the newest
      _resume[key] = pos.inMilliseconds;
    } else if (before == null || _resume.remove(key) == null) {
      return;
    }
    _store.saveResume(_resume);
  }

  Duration? _durationOf(Track t) {
    if (identical(t, _handler.queueManager.state.currentTrack)) {
      final d = _handler.duration;
      if (d != null && d > Duration.zero) return d;
    }
    return t.duration > 0 ? Duration(milliseconds: t.duration) : null;
  }

  Duration? _resumeFor(Track t) {
    final ms = _resume[resumeKeyOf(t)];
    return ms == null ? null : Duration(milliseconds: ms);
  }

  Future<void> dispose() async {
    _ticker?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
