/// The player underneath [DeenAudioHandler], described without just_audio
/// types so the handler's queue logic can be tested with a fake engine.
/// The real one is `JustAudioEngine`.
abstract class AudioEngine {
  /// Position within the current item.
  Stream<Duration> get positionStream;

  /// Duration of the current item (null while unknown).
  Stream<Duration?> get durationStream;

  /// Volume 0.0–1.0.
  Stream<double> get volumeStream;

  /// Index of the current item in the loaded playlist.
  Stream<int?> get currentIndexStream;

  /// Any change of playing / processing / speed / buffering.
  Stream<EngineSnapshot> get snapshotStream;

  Duration get position;
  Duration? get duration;
  bool get playing;
  int? get currentIndex;
  double get volume;
  double get speed;
  EngineProcessing get processing;
  Duration get bufferedPosition;

  /// Loads [paths] as one gapless playlist, positioned at [index] /
  /// [position]. Does not start playback. Returns false when superseded by
  /// a newer load; throws [EngineLoadException] when a file cannot be opened.
  Future<bool> load(List<String> paths, {int index = 0, Duration? position});

  /// Appends [path] to the loaded playlist without interrupting playback.
  Future<void> append(String path);

  /// Inserts [path] at [index] of the loaded playlist without interrupting
  /// playback.
  Future<void> insert(int index, String path);

  /// Removes the item at [index] (never the current one) without
  /// interrupting playback.
  Future<void> removeAt(int index);

  /// Moves the item at [from] to [to] without interrupting playback.
  Future<void> move(int from, int to);

  /// Asks for playback to start. A refusal (browser autoplay policy, no
  /// audio device) arrives on [playFailures], with [playing] back to false.
  Future<void> play();

  /// Each start of playback the platform refused.
  Stream<Object> get playFailures;

  Future<void> pause();
  Future<void> stop();

  /// Seeks within the current item, or to [index] first when given.
  Future<void> seek(Duration position, {int? index});

  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);
  Future<void> setLoop(EngineLoop loop);
  Future<void> dispose();
}

enum EngineProcessing { idle, loading, buffering, ready, completed }

/// Whether the engine itself repeats: nothing, the current item, or the
/// whole playlist (all gapless, done by the backend).
enum EngineLoop { off, one, all }

/// A point-in-time view of the engine for the OS playback state.
class EngineSnapshot {
  const EngineSnapshot({
    required this.playing,
    required this.processing,
    required this.position,
    required this.bufferedPosition,
    required this.speed,
  });

  final bool playing;
  final EngineProcessing processing;
  final Duration position;
  final Duration bufferedPosition;
  final double speed;
}

/// A file could not be opened.
class EngineLoadException implements Exception {
  const EngineLoadException(this.message);
  final String? message;

  @override
  String toString() => 'EngineLoadException: $message';
}

/// No audio backend is available at all (libmpv is not installed).
class EngineUnavailableException implements Exception {
  const EngineUnavailableException(this.message);
  final String? message;

  @override
  String toString() => 'EngineUnavailableException: $message';
}

/// Inserting at [index] done as "append, then move": the move to make once
/// the item has been appended to a playlist that is then [lengthAfterAppend]
/// long, or null when the appended item is already in place (or [index] is
/// out of range, which leaves it at the end).
({int from, int to})? moveAfterAppend(int lengthAfterAppend, int index) {
  final last = lengthAfterAppend - 1;
  if (last <= 0 || index < 0 || index >= last) return null;
  return (from: last, to: index);
}
