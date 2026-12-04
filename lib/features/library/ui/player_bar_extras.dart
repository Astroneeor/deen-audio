// Flutter 3.24+ exports its own RepeatMode; hide it so queue_manager.dart's
// RepeatMode is unambiguous.
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/audio_providers.dart';
import '../../../core/audio/queue_manager.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'player_bar_menus.dart';
import 'player_bar_overflow.dart';
import 'player_button.dart';
import 'queue/queue_panel_host.dart';

/// Right panel: speed, sleep timer, shuffle, repeat, queue and volume. Each part
/// watches only its own value. When the panel is too narrow for all of
/// them, the least-used move into a "More" menu (see [ExtrasFit]). Mute and
/// the volume slider are left out where the platform ignores the app's
/// volume (iOS browsers).
class PlayerBarExtras extends ConsumerWidget {
  const PlayerBarExtras({super.key});

  /// Width of the sleep-timer button: its icon, plus the time left while
  /// that shows (measured with every digit as "0", so a tick never changes
  /// what fits).
  static double _sleepWidth(BuildContext context, String? shape) {
    const bare = 17.0 + SakinaShape.space2 * 2 + SakinaShape.ruleStrong * 2;
    if (shape == null) return bare;
    final text = TextPainter(
      text: TextSpan(
        text: shape,
        style: DefaultTextStyle.of(
          context,
        ).style.copyWith(fontSize: SakinaType.xs, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = text.width;
    text.dispose();
    return bare + SakinaShape.space1 + width.ceilToDouble() + 2;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shape = ref.watch(
      sleepTimerLabelProvider.select((l) => l?.replaceAll(RegExp(r'\d'), '0')),
    );
    final sleepWidth = _sleepWidth(context, shape);
    final volume = ref.watch(volumeControlSupportedProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final fit = ExtrasFit.forWidth(
          box.maxWidth,
          sleepWidth: sleepWidth,
          volume: volume,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (fit.speed) ...[
              const SpeedButton(),
              const SizedBox(width: ExtrasFit.gap),
            ],
            if (fit.sleep) ...[
              const SleepTimerButton(),
              const SizedBox(width: ExtrasFit.gap),
            ],
            if (fit.shuffleRepeat) ...[
              const ShuffleButton(),
              const RepeatButton(),
            ],
            const QueueToggleButton(),
            if (fit.volume) ...[
              const SizedBox(width: ExtrasFit.gap),
              const MuteButton(),
            ],
            if (fit.slider > 0)
              SizedBox(width: fit.slider, child: const PlayerVolumeSlider()),
            if (!fit.all) PlayerOverflowButton(fit: fit),
          ],
        );
      },
    );
  }
}

/// Shuffle on / off.
class ShuffleButton extends ConsumerWidget {
  const ShuffleButton({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(
      queueStateProvider.select((q) => q.valueOrNull?.shuffleEnabled ?? false),
    );
    return PlayerButton(
      tooltip: keyHint(ref, on ? 'Shuffle on' : 'Shuffle off', 'S'),
      size: size,
      icon: Icons.shuffle_rounded,
      active: on,
      onPressed: ref.read(audioPlayerServiceProvider).toggleShuffle,
    );
  }
}

/// Repeat: off, all, one.
class RepeatButton extends ConsumerWidget {
  const RepeatButton({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      queueStateProvider.select(
        (q) => q.valueOrNull?.repeatMode ?? RepeatMode.none,
      ),
    );
    return PlayerButton(
      tooltip: keyHint(ref, switch (mode) {
        RepeatMode.none => 'Repeat off',
        RepeatMode.all => 'Repeat all',
        RepeatMode.one => 'Repeat one',
      }, 'R'),
      size: size,
      icon: mode == RepeatMode.one
          ? Icons.repeat_one_rounded
          : Icons.repeat_rounded,
      active: mode != RepeatMode.none,
      onPressed: ref.read(audioPlayerServiceProvider).cycleRepeat,
    );
  }
}

/// Mute / unmute; its icon follows the volume.
class MuteButton extends ConsumerWidget {
  const MuteButton({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeProvider).valueOrNull ?? 1.0;
    return PlayerButton(
      tooltip: keyHint(ref, volume == 0 ? 'Unmute' : 'Mute', 'M'),
      size: size,
      icon: volume == 0
          ? Icons.volume_off_rounded
          : volume < 0.5
          ? Icons.volume_down_rounded
          : Icons.volume_up_rounded,
      iconSize: 17,
      onPressed: ref.read(audioPlayerServiceProvider).toggleMute,
    );
  }
}
