// Flutter 3.24+ exports its own RepeatMode; hide it so queue_manager.dart's
// RepeatMode is unambiguous.
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/queue_manager.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'player_bar_menus.dart';
import 'player_button.dart';
import 'queue/queue_panel_host.dart';

/// Right panel: speed, sleep timer, shuffle, repeat, queue and volume. Each part
/// watches only its own value.
class PlayerBarExtras extends StatelessWidget {
  const PlayerBarExtras({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SpeedButton(),
        SizedBox(width: SakinaShape.space1),
        SleepTimerButton(),
        SizedBox(width: SakinaShape.space1),
        _ShuffleButton(),
        _RepeatButton(),
        QueueToggleButton(),
        SizedBox(width: SakinaShape.space1),
        _Volume(),
      ],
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

class _Volume extends ConsumerWidget {
  const _Volume();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeProvider).valueOrNull ?? 1.0;
    final svc = ref.read(audioPlayerServiceProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerButton(
          tooltip: volume == 0 ? 'Unmute (M)' : 'Mute (M)',
          icon: volume == 0
              ? Icons.volume_off_rounded
              : volume < 0.5
              ? Icons.volume_down_rounded
              : Icons.volume_up_rounded,
          iconSize: 17,
          onPressed: svc.toggleMute,
        ),
        SizedBox(
          width: 84,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
            ),
            child: Slider(
              value: volume.clamp(0.0, 1.0),
              semanticFormatterCallback: (v) => 'Volume ${(v * 100).round()}%',
              onChanged: svc.setVolume,
            ),
          ),
        ),
      ],
    );
  }
}
