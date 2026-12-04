import 'package:rxdart/rxdart.dart';

import '../models/track.dart';
import 'queue_state.dart';

export 'queue_state.dart';

/// Manages the playback queue: ordering, shuffle, and repeat.
/// Pure Dart — no Flutter dependencies.
/// Exposes a [BehaviorSubject] so new listeners immediately receive
/// the current state without waiting for the next change.
class QueueManager {
  final _subject = BehaviorSubject<QueueState>.seeded(const QueueState());
  List<Track> _originalQueue = [];

  Stream<QueueState> get stream => _subject.stream;
  QueueState get state => _subject.value;

  void _setState(QueueState s) => _subject.add(s);

  void setQueue(List<Track> input, {int startIndex = 0}) {
    final tracks = _distinct(input);
    _originalQueue = List.from(tracks);
    final start = _clampIndex(startIndex, tracks.length);
    final q = state.shuffleEnabled
        ? _shuffled(tracks, start)
        : List<Track>.from(tracks);
    _setState(
      state.copyWith(queue: q, currentIndex: state.shuffleEnabled ? 0 : start),
    );
  }

  /// The queue in the order it was given, before any shuffle.
  List<Track> get originalQueue => List.unmodifiable(_originalQueue);

  /// Puts back a saved queue: [original] in its given order, played in
  /// [order] (indices into [original], the saved shuffle) when given, at
  /// [index] of the played order. Shuffle and repeat are left as they are.
  void restore(List<Track> input, {List<int>? order, int index = 0}) {
    final original = _distinct(input);
    _originalQueue = List.from(original);
    final valid =
        order != null &&
        order.length == original.length &&
        order.every((i) => i >= 0 && i < original.length);
    final q = valid ? [for (final i in order) original[i]] : List.of(original);
    _setState(
      state.copyWith(queue: q, currentIndex: _clampIndex(index, q.length)),
    );
  }

  /// The played order as indices into [originalQueue] (identity match), or
  /// null when it is the original order.
  List<int>? get playedOrder {
    if (!state.shuffleEnabled) return null;
    return [
      for (final t in state.queue)
        _originalQueue.indexWhere((o) => identical(o, t)),
    ];
  }

  void addTrack(Track added) {
    final track = _own(added);
    _originalQueue.add(track);
    _setState(state.copyWith(queue: [...state.queue, track]));
  }

  /// Queues [track] to play right after the current one.
  void insertNext(Track added) {
    if (state.queue.isEmpty) return setQueue([added]);
    final track = _own(added);
    final current = state.currentTrack;
    final at = _originalQueue.indexWhere((t) => identical(t, current));
    _originalQueue.insert(at < 0 ? _originalQueue.length : at + 1, track);
    final q = List<Track>.from(state.queue)
      ..insert(state.currentIndex + 1, track);
    _setState(state.copyWith(queue: q));
  }

  /// Removes the track at [index]; the current track is never removed.
  void removeAt(int index) {
    final q = state.queue;
    if (index < 0 || index >= q.length || index == state.currentIndex) return;
    final gone = q[index];
    final o = _originalQueue.indexWhere((t) => identical(t, gone));
    if (o >= 0) _originalQueue.removeAt(o);
    _setState(
      state.copyWith(
        queue: [...q]..removeAt(index),
        currentIndex: index < state.currentIndex
            ? state.currentIndex - 1
            : state.currentIndex,
      ),
    );
  }

  /// Moves the track at [from] so it ends up at [to]; the current track
  /// stays current. Unshuffled, this is also the new original order.
  void move(int from, int to) {
    final q = [...state.queue];
    if (from < 0 || from >= q.length || to < 0 || to >= q.length) return;
    q.insert(to, q.removeAt(from));
    if (!state.shuffleEnabled) _originalQueue = List.from(q);
    _setState(
      state.copyWith(
        queue: q,
        currentIndex: indexAfterMove(state.currentIndex, from, to),
      ),
    );
  }

  /// Manual skip to the next track. Returns new index or null at the end.
  int? next() => _moveTo(state.nextIndex);

  /// Call when the current track finished playing by itself. Honours
  /// repeat-one (same index again). Returns null when the queue has ended.
  int? onTrackCompleted() => _moveTo(state.completedIndex);

  /// Move to previous track. Returns new index or null if at start.
  int? previous() => _moveTo(state.prevIndex);

  int? _moveTo(int? idx) {
    if (idx == null) return null;
    _setState(state.copyWith(currentIndex: idx));
    return idx;
  }

  void jumpTo(int index) {
    _setState(
      state.copyWith(currentIndex: _clampIndex(index, state.queue.length)),
    );
  }

  void setShuffleEnabled(bool enabled) {
    if (enabled == state.shuffleEnabled) return;
    if (enabled) {
      final shuffled = _shuffled(List.from(_originalQueue), state.currentIndex);
      _setState(
        state.copyWith(queue: shuffled, currentIndex: 0, shuffleEnabled: true),
      );
    } else {
      final current = state.currentTrack;
      // Match by identity: ids collide for unsaved tracks and for a track
      // that was queued twice.
      final restored = _originalQueue.indexWhere((t) => identical(t, current));
      _setState(
        state.copyWith(
          queue: List.from(_originalQueue),
          currentIndex: _clampIndex(restored, _originalQueue.length),
          shuffleEnabled: false,
        ),
      );
    }
  }

  void setRepeatMode(RepeatMode mode) =>
      _setState(state.copyWith(repeatMode: mode));

  /// Empties the queue. Shuffle and repeat are user settings and survive.
  void clear() {
    _originalQueue = [];
    _setState(state.copyWith(queue: const [], currentIndex: 0));
  }

  /// [track], or a copy when that very object is already queued. Entries
  /// are told apart by identity (which one is current, where it sits in the
  /// original order), so the same object must never be queued twice.
  Track _own(Track track) =>
      _originalQueue.any((t) => identical(t, track)) ? track.copy() : track;

  List<Track> _distinct(List<Track> tracks) {
    final seen = Set<Track>.identity();
    return [for (final t in tracks) seen.add(t) ? t : t.copy()];
  }

  /// Clamps [index] into `0..length-1`; 0 for an empty list.
  int _clampIndex(int index, int length) =>
      length == 0 ? 0 : index.clamp(0, length - 1);

  List<Track> _shuffled(List<Track> tracks, int pivot) {
    if (tracks.isEmpty) return [];
    final clamp = _clampIndex(pivot, tracks.length);
    final head = tracks[clamp];
    final tail = List<Track>.from(tracks)..removeAt(clamp);
    tail.shuffle();
    return [head, ...tail];
  }

  void dispose() => _subject.close();
}

/// Where the entry at [index] is after the entry at [from] was moved to
/// [to]. Arithmetic, so it holds whatever the entries are.
int indexAfterMove(int index, int from, int to) {
  if (index == from) return to;
  if (from < index && to >= index) return index - 1;
  if (from > index && to <= index) return index + 1;
  return index;
}
