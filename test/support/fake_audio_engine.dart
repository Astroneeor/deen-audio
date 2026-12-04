import 'dart:async';

import 'package:deen_audio/core/audio/audio_engine.dart';
import 'package:rxdart/rxdart.dart';

/// An [AudioEngine] that records what it is asked to do and lets a test
/// drive its position, index and completion.
class FakeAudioEngine implements AudioEngine {
  final calls = <String>[];
  List<String> loadedPaths = const [];
  final failPaths = <String>{};

  /// Completes loads only when the test completes it (null: at once).
  Completer<void>? loadGate;

  /// The platform refuses to start playback (a browser's autoplay policy).
  bool refusePlay = false;

  /// Where the backend ends up after a load instead of the asked index (it
  /// moved past a file it could not open).
  int? indexAfterLoad;

  final _failures = StreamController<Object>.broadcast();

  @override
  Stream<Object> get playFailures => _failures.stream;

  final _position = BehaviorSubject<Duration>.seeded(Duration.zero);
  final _duration = BehaviorSubject<Duration?>.seeded(null);
  final _volume = BehaviorSubject<double>.seeded(1.0);
  final _index = BehaviorSubject<int?>.seeded(null);
  final _snapshots = StreamController<EngineSnapshot>.broadcast();

  bool _playing = false;
  double _speed = 1.0;
  EngineProcessing _processing = EngineProcessing.idle;
  EngineLoop loop = EngineLoop.off;

  /// Whether a seek reports its new position at once (a real player takes
  /// a moment, and may report old positions first).
  bool reportSeeks = true;

  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration?> get durationStream => _duration.stream;
  @override
  Stream<double> get volumeStream => _volume.stream;
  @override
  Stream<int?> get currentIndexStream => _index.stream;
  @override
  Stream<EngineSnapshot> get snapshotStream => _snapshots.stream;

  @override
  Duration get position => _position.value;
  @override
  Duration? get duration => _duration.value;
  @override
  bool get playing => _playing;
  @override
  int? get currentIndex => _index.value;
  @override
  double get volume => _volume.value;
  @override
  double get speed => _speed;
  @override
  EngineProcessing get processing => _processing;
  @override
  Duration get bufferedPosition => Duration.zero;

  void _emit() => _snapshots.add(
    EngineSnapshot(
      playing: _playing,
      processing: _processing,
      position: position,
      bufferedPosition: Duration.zero,
      speed: _speed,
    ),
  );

  // ── Test controls ─────────────────────────────────────────────────────────

  void setPosition(Duration p) => _position.add(p);
  void setDuration(Duration? d) => _duration.add(d);

  /// The backend moved on to [index] by itself (gapless advance).
  void advanceTo(int index) {
    _index.add(index);
    _position.add(Duration.zero);
  }

  /// The backend lost what it was playing (connection gone, file removed)
  /// and still says it is playing.
  void breakOff() {
    _processing = EngineProcessing.idle;
    _emit();
  }

  /// The end of the playlist was reached with no loop.
  void complete() {
    _processing = EngineProcessing.completed;
    _emit();
  }

  // ── AudioEngine ───────────────────────────────────────────────────────────

  @override
  Future<bool> load(
    List<String> paths, {
    int index = 0,
    Duration? position,
  }) async {
    calls.add('load $index ${position?.inSeconds ?? 0}');
    _processing = EngineProcessing.loading;
    if (loadGate != null) await loadGate!.future;
    if (failPaths.contains(paths[index])) {
      _processing = EngineProcessing.idle;
      throw const EngineLoadException('cannot open');
    }
    loadedPaths = List.of(paths);
    _index.add(indexAfterLoad ?? index);
    _position.add(position ?? Duration.zero);
    _processing = EngineProcessing.ready;
    _emit();
    return true;
  }

  @override
  Future<void> append(String path) async {
    calls.add('append $path');
    loadedPaths = [...loadedPaths, path];
  }

  @override
  Future<void> insert(int index, String path) async {
    calls.add('insert $index $path');
    loadedPaths = [...loadedPaths]..insert(index, path);
    final i = _index.value;
    if (i != null && index <= i) _index.add(i + 1);
  }

  @override
  Future<void> removeAt(int index) async {
    calls.add('remove $index');
    loadedPaths = [...loadedPaths]..removeAt(index);
    final i = _index.value;
    if (i != null && index < i) _index.add(i - 1);
  }

  @override
  Future<void> move(int from, int to) async {
    calls.add('move $from>$to');
    final i = _index.value;
    final paths = [...loadedPaths];
    final order = List.generate(paths.length, (k) => k);
    paths.insert(to, paths.removeAt(from));
    order.insert(to, order.removeAt(from));
    loadedPaths = paths;
    if (i != null) _index.add(order.indexOf(i));
  }

  @override
  Future<void> play() async {
    calls.add('play');
    _playing = true;
    _emit();
    if (refusePlay) {
      // As JustAudioEngine does: back to paused, then the failure.
      _playing = false;
      _emit();
      _failures.add(StateError('NotAllowedError'));
    }
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _playing = false;
    _emit();
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    _playing = false;
    _processing = EngineProcessing.idle;
    _emit();
  }

  @override
  Future<void> seek(Duration position, {int? index}) async {
    calls.add(
      index == null
          ? 'seek ${position.inSeconds}'
          : 'seek ${position.inSeconds} @$index',
    );
    // Like just_audio, a player that is still loading drops the seek.
    if (_processing == EngineProcessing.loading) return;
    if (index != null) _index.add(index);
    if (reportSeeks) _position.add(position);
  }

  @override
  Future<void> setVolume(double volume) async => _volume.add(volume);

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    _emit();
  }

  @override
  Future<void> setLoop(EngineLoop loop) async => this.loop = loop;

  @override
  Future<void> dispose() async {}
}
