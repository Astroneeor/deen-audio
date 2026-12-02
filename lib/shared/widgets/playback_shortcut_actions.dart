import 'package:flutter/material.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/theme/sakina_tokens.dart';
import 'playback_shortcut_scope.dart';

/// What each [PlaybackShortcut] does to playback.
class PlaybackShortcutActions {
  const PlaybackShortcutActions(this._svc);

  final AudioPlayerService _svc;

  static const seekStep = Duration(seconds: 10);

  /// Runs [shortcut]; [PlaybackShortcut.showHelp] is the caller's (it needs
  /// a BuildContext) and does nothing here.
  void run(PlaybackShortcut shortcut) {
    switch (shortcut) {
      case PlaybackShortcut.togglePlay:
        _svc.togglePlay();
      case PlaybackShortcut.seekForward:
        _svc.seekBy(seekStep);
      case PlaybackShortcut.seekBackward:
        _svc.seekBy(-seekStep);
      case PlaybackShortcut.next:
        _svc.skipNext();
      case PlaybackShortcut.previous:
        _svc.skipPrevious();
      case PlaybackShortcut.volumeUp:
        _svc.changeVolumeBy(AudioPlayerService.volumeStep);
      case PlaybackShortcut.volumeDown:
        _svc.changeVolumeBy(-AudioPlayerService.volumeStep);
      case PlaybackShortcut.toggleMute:
        _svc.toggleMute();
      case PlaybackShortcut.toggleShuffle:
        _svc.toggleShuffle();
      case PlaybackShortcut.cycleRepeat:
        _svc.cycleRepeat();
      case PlaybackShortcut.speedUp:
        _svc.changeSpeedBy(AudioPlayerService.speedStep);
      case PlaybackShortcut.speedDown:
        _svc.changeSpeedBy(-AudioPlayerService.speedStep);
      case PlaybackShortcut.showHelp:
        break;
    }
  }
}

/// Shows the keyboard shortcuts cheat sheet.
Future<void> showPlaybackShortcutsSheet(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const PlaybackShortcutsSheet(),
  );
}

/// The keyboard shortcuts, two columns: keys and what they do.
class PlaybackShortcutsSheet extends StatelessWidget {
  const PlaybackShortcutsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Dialog(
      backgroundColor: sk.surface,
      shape: RoundedRectangleBorder(
        borderRadius: SakinaShape.radius,
        side: BorderSide(color: sk.rule),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(SakinaShape.space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Keyboard shortcuts', style: context.display(SakinaType.lg)),
              const SizedBox(height: SakinaShape.space4),
              for (final (keys, action) in playbackShortcutHelp)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SakinaShape.space1,
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: 168, child: _Keys(keys)),
                      Expanded(
                        child: Text(
                          action,
                          style: TextStyle(color: sk.text, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: SakinaShape.space4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Close', style: TextStyle(color: sk.accentText)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keys extends StatelessWidget {
  const _Keys(this.keys);

  final String keys;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SakinaShape.space2,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: sk.raised,
          borderRadius: SakinaShape.radius,
          border: Border.all(color: sk.rule),
        ),
        child: Text(
          keys,
          style: TextStyle(
            color: sk.text,
            fontSize: SakinaType.xs,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
