/// What the hifz loop wants done at a playback position.
enum LoopStep {
  /// Keep playing.
  none,

  /// The range just ended and is to be played again: seek to its start
  /// (after the pause between repeats, if any).
  restart,

  /// The range has been played the asked number of times: stop looping and
  /// let playback carry on.
  done,

  /// Playback left the range (the user sought away): stop looping.
  left,
}

/// Decides, from playback positions, when a span of a recording (one ayah or
/// a range of ayahs) has ended and should play again. Pure logic: the hifz
/// controller feeds it positions and does the seeking.
class AyahLoop {
  AyahLoop({
    required this.start,
    required this.end,
    this.times,
    this.endMargin = defaultEndMargin,
  }) : assert(end > start),
       assert(times == null || times > 0);

  /// Where the span starts and ends in the recording.
  final Duration start, end;

  /// Total plays wanted; null loops until stopped.
  final int? times;

  /// How early the end is taken, so the next ayah's first sound never
  /// bleeds in between position updates.
  final Duration endMargin;

  static const defaultEndMargin = Duration(milliseconds: 150);

  /// Position updates come at most this far apart (in real time).
  static const positionTick = Duration(milliseconds: 200);

  /// The margin for a span that runs to the end of the recording, played at
  /// [speed]. There a missed end is not a little bleed: the player moves on
  /// to the next track and the loop is lost. Two position updates always
  /// fall inside this margin.
  static Duration marginAtTrackEnd(double speed) => Duration(
    milliseconds: (positionTick.inMilliseconds * 2.5 * speed.clamp(0.5, 2.0))
        .round(),
  );

  /// Positions this far outside the span mean the user sought away.
  static const tolerance = Duration(seconds: 2);

  /// Plays finished so far.
  int completed = 0;

  /// False until playback is inside the span: right after a seek to the
  /// start, the player can still report positions from before it.
  bool _inside = false;

  /// Call after seeking to [start] (also when starting): positions are
  /// ignored until playback is back inside the span.
  void restarted() => _inside = false;

  LoopStep onPosition(Duration pos) {
    final endAt = end - endMargin;
    if (!_inside) {
      if (pos >= start - tolerance && pos < endAt) _inside = true;
      return LoopStep.none;
    }
    if (pos < start - tolerance || pos > end + tolerance) return LoopStep.left;
    if (pos < endAt) return LoopStep.none;
    completed++;
    if (times != null && completed >= times!) return LoopStep.done;
    _inside = false;
    return LoopStep.restart;
  }
}
