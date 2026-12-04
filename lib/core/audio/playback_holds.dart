/// Pauses the app made itself and means to end: for an athan, or for the
/// silence between two repeats of a hifz loop. Anything else that touches
/// the transport in between (the user, OS media keys, the sleep timer, a new
/// queue) [release]s them, so a pause made on purpose is never undone.
class PlaybackHolds {
  bool _alert = false;
  Duration? _gapResumeAt;

  /// Paused for an alert sound, with a resume owed.
  bool get alert => _alert;

  /// In the silence between two repeats.
  bool get inGap => _gapResumeAt != null;

  /// Ends both holds. Returns where the gap meant to carry on from, if one
  /// was open: the caller seeks there, so whenever playback starts again it
  /// starts the repeat rather than whatever follows it.
  Duration? release() {
    final at = _gapResumeAt;
    _alert = false;
    _gapResumeAt = null;
    return at;
  }

  void holdForAlert() => _alert = true;

  void holdForGap(Duration resumeAt) => _gapResumeAt = resumeAt;
}
