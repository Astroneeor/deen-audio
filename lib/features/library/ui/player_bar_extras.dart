// Flutter 3.24+ exports its own RepeatMode; hide it so queue_manager.dart's
// RepeatMode is unambiguous.
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/queue_manager.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'player_bar_menus.dart';
import 'player_bar_overflow.dart';
import 'player_button.dart';
import 'queue/queue_panel_host.dart';

/// Right panel: speed, sleep timer, shuffle, repeat, queue and volume. Each part
/// watches only its own value. When the panel is too narrow for all of
/// them, the least-used move into a "More" menu (see [ExtrasFit]).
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
    return LayoutBuilder(
      builder: (context, box) {
        final fit = ExtrasFit.forWidth(box.maxWidth, sleepWidth: sleepWidth);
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
              const _ShuffleButton(),
              const _RepeatButton(),
            ],
            const QueueToggleButton(),
            const SizedBox(width: ExtrasFit.gap),
            const _MuteButton(),
            if (fit.slider > 0)
              SizedBox(width: fit.slider, child: const PlayerVolumeSlider()),
            if (!fit.all) PlayerOverflowButton(fit: fit),
          ],
        );
      },
    );
  }
}

class _ShuffleButton extends ConsumerWidget {
  const _ShuffleButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(
      queueStateProvider.select((q) => q.valueOrNull?.shuffleEnabled ?? false),
    );
    return PlayerButton(
      tooltip: on ? 'Shuffle on (S)' : 'Shuffle off (S)',
      icon: Icons.shuffle_rounded,
      active: on,
      onPressed: ref.read(audioPlayerServiceProvider).toggleShuffle,
    );
  }
}

class _RepeatButton extends ConsumerWidget {
  const _RepeatButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      queueStateProvider.select(
        (q) => q.valueOrNull?.repeatMode ?? RepeatMode.none,
      ),
    );
    return PlayerButton(
      tooltip: switch (mode) {
        RepeatMode.none => 'Repeat off (R)',
        RepeatMode.all => 'Repeat all (R)',
        RepeatMode.one => 'Repeat one (R)',
      },
      icon: mode == RepeatMode.one
          ? Icons.repeat_one_rounded
          : Icons.repeat_rounded,
      active: mode != RepeatMode.none,
      onPressed: ref.read(audioPlayerServiceProvider).cycleRepeat,
    );
  }
}

class _MuteButton extends ConsumerWidget {
  const _MuteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeProvider).valueOrNull ?? 1.0;
    return PlayerButton(
      tooltip: volume == 0 ? 'Unmute (M)' : 'Mute (M)',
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
