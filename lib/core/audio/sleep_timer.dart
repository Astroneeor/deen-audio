import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/track.dart';
import 'audio_player_service.dart';

/// The sleep timer: off, counting down to [endsAt], or waiting for the end
/// of the current track.
class SleepTimerState {
  const SleepTimerState({this.endsAt, this.endOfTrack = false});

  static const off = SleepTimerState();

  /// When playback stops (UTC); null unless counting down.
  final DateTime? endsAt;

  /// Stops when the current surah / track ends.
  final bool endOfTrack;

  bool get active => endsAt != null || endOfTrack;
}

/// Stops playback after a while, or at the end of the current track, fading
/// the sound out over the last [fadeLength]. The fade lowers the output
/// only: the user's volume is untouched and comes back for the next play.
class SleepTimerController extends StateNotifier<SleepTimerState> {
  SleepTimerController(this._audio, {DateTime Function()? now})
    : _now = now ?? (() => DateTime.now().toUtc()),
      super(SleepTimerState.off);

  final AudioPlayerService _audio;
  final DateTime Function() _now;

  static const fadeLength = Duration(seconds: 10);
  static const _tick = Duration(milliseconds: 250);

  /// The choices offered, in minutes.
  static const presets = [15, 30, 45, 60];

  Timer? _timer;
  StreamSubscription<Object?>? _positionSub, _queueSub;
  Track? _startTrack;
  Duration _lastPosition = Duration.zero;
  bool _fading = false;

  /// Stops playback [after] from now.
  void start(Duration after) {
    _reset();
    state = SleepTimerState(endsAt: _now().add(after));
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  /// Stops playback when the current track ends.
  void startEndOfTrack() {
    _reset();
    final track = _audio.queueState.currentTrack;
    if (track == null) return;
    _startTrack = track;
    state = const SleepTimerState(endOfTrack: true);
    // The track, not its index: shuffling moves the playing track to
    // another index without ending it.
    _queueSub = _audio.queueStateStream.listen((s) {
      if (!identical(s.currentTrack, _startTrack)) _finish();
    });
    _positionSub = _audio.positionStream.listen(_onTrackPosition);
  }

  /// Turns the timer off and puts the sound back.
  void cancel() {
    _reset();
    state = SleepTimerState.off;
  }

  void _onTick() {
    final endsAt = state.endsAt;
    if (endsAt == null) return;
    final left = endsAt.difference(_now());
    if (left <= Duration.zero) {
      _finish();
      return;
    }
    if (left < fadeLength) _fadeTo(_level(left));
  }

  void _onTrackPosition(Duration pos) {
    final d = _audio.duration;
    // A track that loops (repeat one) jumps back from its last seconds
    // instead of ending.
    final wrapped = _fading && pos < _lastPosition - const Duration(seconds: 5);
    _lastPosition = pos;
    if (d == null || d <= Duration.zero) return;
    if (wrapped) {
      _finish();
      return;
    }
    final left = d - pos;
    if (left <= const Duration(milliseconds: 200)) {
      _finish();
      return;
    }
    _fading = left < fadeLength;
    _fadeTo(_fading ? _level(left) : 1);
  }

  double _applied = 1;

  void _fadeTo(double level) {
    if (level == _applied) return;
    _applied = level;
    _audio.setFadeLevel(level);
  }

  static double _level(Duration left) =>
      left.inMilliseconds / fadeLength.inMilliseconds;

  Future<void> _finish() async {
    _reset(restoreVolume: false);
    state = SleepTimerState.off;
    await _audio.pause();
    _applied = 1;
    await _audio.setFadeLevel(1);
  }

  void _reset({bool restoreVolume = true}) {
    _timer?.cancel();
    _timer = null;
    _positionSub?.cancel();
    _queueSub?.cancel();
    _positionSub = _queueSub = null;
    _startTrack = null;
    _lastPosition = Duration.zero;
    _fading = false;
    if (restoreVolume && _applied != 1) {
      _applied = 1;
      _audio.setFadeLevel(1);
    }
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }
}

/// Provides the sleep timer and its state (off / counting down / end of
/// track) for the player bar.
final sleepTimerProvider =
    StateNotifierProvider<SleepTimerController, SleepTimerState>(
      (ref) => SleepTimerController(ref.watch(audioPlayerServiceProvider)),
    );

/// Time left on the sleep timer, ticking each second while it counts down;
/// null when it is off or set to the end of the track.
final sleepTimeLeftProvider = StreamProvider.autoDispose<Duration?>((ref) {
  final endsAt = ref.watch(sleepTimerProvider.select((s) => s.endsAt));
  if (endsAt == null) return Stream.value(null);
  Duration left() {
    final d = endsAt.difference(DateTime.now().toUtc());
    return d.isNegative ? Duration.zero : d;
  }

  return Stream.periodic(
    const Duration(seconds: 1),
    (_) => left(),
  ).startWith(left());
});

extension<T> on Stream<T> {
  Stream<T> startWith(T first) async* {
    yield first;
    yield* this;
  }
}
