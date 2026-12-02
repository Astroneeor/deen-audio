import '../models/track.dart';

/// Tells feature code (play history) once per track that it started
/// playing, with its duration: the stored one, or the measured one once the
/// engine knows it (scanned files carry none). A session restored paused is
/// not reported until it actually plays.
class TrackStartReporter {
  /// Called once a track has started, with its duration (null if unknown).
  void Function(Track track, Duration? duration)? onTrackStarted;

  Track? _reported;
  Track? _pending;

  /// [track] is the current track and playing: report it unless it already
  /// was (repeat-one, pause and resume).
  void started(Track? track) {
    if (track == null || identical(track, _reported)) return;
    _reported = track;
    _pending = null;
    if (track.duration > 0) {
      onTrackStarted?.call(track, Duration(milliseconds: track.duration));
    } else {
      _pending = track;
    }
  }

  /// The engine measured the current item's duration.
  void measured(Track? current, Duration? duration) {
    final t = _pending;
    if (t == null || duration == null || !identical(t, current)) return;
    _pending = null;
    onTrackStarted?.call(t, duration);
  }

  /// Nothing is loaded any more; the next start is reported again.
  void reset() {
    _reported = null;
    _pending = null;
  }
}
