import '../../../core/audio/audio_player_service.dart';

/// The playback calls athan alerts need; implemented over
/// [AudioPlayerService] by [ServiceAlertAudio].
abstract class AlertAudio {
  bool get isPlaying;
  Future<void> pause();
  Future<void> resume();

  /// Completes when the sound ends or [stopAlert] is called.
  Future<void> playAlert(String path);
  Future<void> stopAlert();
}

class ServiceAlertAudio implements AlertAudio {
  ServiceAlertAudio(this._service);
  final AudioPlayerService _service;

  @override
  bool get isPlaying => _service.isPlaying;
  @override
  Future<void> pause() => _service.pause();
  @override
  Future<void> resume() => _service.resume();
  @override
  Future<void> playAlert(String path) => _service.playAlert(path);
  @override
  Future<void> stopAlert() => _service.stopAlert();
}

/// How alert sounds interact with what the user is listening to.
///
/// - Athan: what is playing is paused, the athan plays, and — when the user
///   keeps "Resume after the athan" on — playback resumes once it ends or is
///   stopped. If another athan starts meanwhile, only the last one resumes.
/// - Chime: about a second long, so it plays over without pausing anything.
class AthanPlayback {
  AthanPlayback(this._audio);

  final AlertAudio _audio;
  int _generation = 0;
  bool _resumeOwed = false;

  Future<void> playAthan(String path, {required bool resumeAfter}) async {
    final generation = ++_generation;
    if (_audio.isPlaying) {
      _resumeOwed = true;
      await _audio.pause();
    }
    try {
      await _audio.playAlert(path);
    } finally {
      if (generation == _generation) {
        final owed = _resumeOwed;
        _resumeOwed = false;
        if (owed && resumeAfter) await _audio.resume();
      }
    }
  }

  Future<void> playChime(String path) => _audio.playAlert(path);

  /// Stops the alert sound (the notification's "Stop athan").
  Future<void> stop() => _audio.stopAlert();
}
