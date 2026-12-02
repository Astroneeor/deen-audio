import '../../../core/notifications/alert_notifier.dart';
import 'alert_plan.dart';
import 'alert_sounds.dart';
import 'alert_text.dart';
import 'athan_playback.dart';
import 'prayer_alert_settings.dart';

/// Delivers due alerts — notification first, then the chime or athan — and
/// handles clicks on the notifications.
class AthanController {
  AthanController({
    required AlertNotifier notifier,
    required AthanPlayback playback,
    required AlertSounds sounds,
    required PrayerAlertSettings Function() settings,
  })  : _notifier = notifier,
        _playback = playback,
        _sounds = sounds,
        _settings = settings;

  final AlertNotifier _notifier;
  final AthanPlayback _playback;
  final AlertSounds _sounds;
  final PrayerAlertSettings Function() _settings;

  /// Completes when the sound (if any) has finished.
  Future<void> deliver(DueAlert due) async {
    if (!due.show) return;
    await _notifier.show(notificationFor(due));
    switch (due.mode) {
      case AlertMode.athan:
        final athan = await _sounds.athan();
        if (athan != null) {
          await _playback.playAthan(
            athan,
            resumeAfter: _settings().resumeAfterAthan,
          );
          return;
        }
        // No athan downloaded or chosen yet: the chime still marks the time.
        await _chime();
      case AlertMode.chime:
        await _chime();
      case AlertMode.silent:
      case AlertMode.off:
        break;
    }
  }

  Future<void> _chime() async {
    final chime = await _sounds.chime();
    if (chime != null) await _playback.playChime(chime);
  }

  /// Plays the athan now, as a preview from Settings.
  Future<void> preview() async {
    final athan = await _sounds.athan();
    if (athan != null) {
      await _playback.playAthan(
        athan,
        resumeAfter: _settings().resumeAfterAthan,
      );
    }
  }

  Future<void> stop() => _playback.stop();

  /// "Stop athan" stops the sound; any other click should open the Prayer
  /// screen, which this returns true for.
  Future<bool> handleTap(NotificationTap tap) async {
    if (tap.isStopAthan) {
      await _playback.stop();
      return false;
    }
    return true;
  }
}
