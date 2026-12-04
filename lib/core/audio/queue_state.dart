import '../models/track.dart';

enum RepeatMode { none, one, all }

/// Immutable snapshot of the queue at a point in time.
class QueueState {
  final List<Track> queue;
  final int currentIndex;
  final bool shuffleEnabled;
  final RepeatMode repeatMode;

  const QueueState({
    this.queue = const [],
    this.currentIndex = 0,
    this.shuffleEnabled = false,
    this.repeatMode = RepeatMode.none,
  });

  Track? get currentTrack =>
      queue.isEmpty ? null : queue[currentIndex.clamp(0, queue.length - 1)];

  bool get hasNext => nextIndex != null;
  bool get hasPrevious => prevIndex != null;

  /// Target of a manual "next". Repeat-one does not pin the user to the
  /// current track here — it only applies when a track finishes on its own.
  int? get nextIndex {
    if (queue.isEmpty) return null;
    final n = currentIndex + 1;
    if (n < queue.length) return n;
    if (repeatMode == RepeatMode.all) return 0;
    return null;
  }

  /// Target once the current track has played to its end.
  int? get completedIndex {
    if (queue.isEmpty) return null;
    if (repeatMode == RepeatMode.one) return currentIndex;
    return nextIndex;
  }

  int? get prevIndex {
    if (queue.isEmpty) return null;
    final p = currentIndex - 1;
    if (p >= 0) return p;
    if (repeatMode == RepeatMode.all) return queue.length - 1;
    return null;
  }

  QueueState copyWith({
    List<Track>? queue,
    int? currentIndex,
    bool? shuffleEnabled,
    RepeatMode? repeatMode,
  }) {
    return QueueState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
    );
  }
}
