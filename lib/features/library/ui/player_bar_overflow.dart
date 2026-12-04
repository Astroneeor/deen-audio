import 'dart:math' as math;

// Flutter 3.24+ exports its own RepeatMode; hide it so queue_manager.dart's
// RepeatMode is unambiguous.
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/queue_manager.dart';
import '../../../core/audio/sleep_timer.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'player_bar_menus.dart';
import 'player_button.dart';

/// Which of the player bar's secondary controls fit in a given width. The
/// queue button always shows, and mute where the app can set the volume; the others give way in this order
/// and move into the "More" menu: the volume slider, speed, the sleep timer,
/// then shuffle and repeat.
@immutable
class ExtrasFit {
  const ExtrasFit({
    required this.slider,
    this.speed = true,
    this.sleep = true,
    this.shuffleRepeat = true,
    this.volume = true,
  });

  /// Width of the volume slider; 0 when it is in the menu.
  final double slider;
  final bool speed;
  final bool sleep;
  final bool shuffleRepeat;

  /// False where the platform ignores the app's volume: no mute button and
  /// no slider, in the bar or the menu.
  final bool volume;

  /// Nothing is in the menu, so the "More" button is not shown.
  bool get all => (slider > 0 || !volume) && speed && sleep && shuffleRepeat;

  static const button = 32.0;
  static const gap = SakinaShape.space1;
  static const speedWidth = 56.0;
  static const sliderMax = 84.0;
  static const sliderMin = 44.0;

  /// The fit for [width], with the sleep-timer button [sleepWidth] wide (it
  /// grows while it shows the time left).
  factory ExtrasFit.forWidth(
    double width, {
    required double sleepWidth,
    bool volume = true,
  }) {
    final fixed = volume ? button + gap + button : button; // queue, mute
    const speedW = speedWidth + gap;
    final sleepW = sleepWidth + gap;
    const pairW = button * 2;
    final full = fixed + speedW + sleepW + pairW;
    if (!volume) {
      var need = full;
      if (need <= width) return const ExtrasFit(slider: 0, volume: false);
      need += button - speedW; // with the More button
      if (need <= width) {
        return const ExtrasFit(slider: 0, speed: false, volume: false);
      }
      return ExtrasFit(
        slider: 0,
        speed: false,
        sleep: false,
        shuffleRepeat: need - sleepW <= width,
        volume: false,
      );
    }
    if (width >= full + sliderMin) {
      return ExtrasFit(
        slider: math.min(sliderMax, (width - full).floorToDouble()),
      );
    }
    var need = full + button; // with the More button
    if (need <= width) return const ExtrasFit(slider: 0);
    need -= speedW;
    if (need <= width) return const ExtrasFit(slider: 0, speed: false);
    need -= sleepW;
    if (need <= width) {
      return const ExtrasFit(slider: 0, speed: false, sleep: false);
    }
    return const ExtrasFit(
      slider: 0,
      speed: false,
      sleep: false,
      shuffleRepeat: false,
    );
  }
}

enum _More { speed, sleep, shuffle, repeat }

/// The player bar's "More" button: a menu of the controls [fit] left out.
class PlayerOverflowButton extends ConsumerWidget {
  const PlayerOverflowButton({super.key, required this.fit});

  final ExtrasFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Lit while something it holds is on: a changed speed or a sleep timer.
    final speed = ref.watch(speedProvider).valueOrNull ?? 1.0;
    final active =
        (!fit.speed && (speed - 1.0).abs() > 0.001) ||
        (!fit.sleep && ref.watch(sleepTimerProvider.select((t) => t.active)));
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: 'More controls',
        icon: Icons.more_horiz_rounded,
        active: active,
        onPressed: () => _open(context, ref),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final svc = ref.read(audioPlayerServiceProvider);
    final queue = ref.read(queueStateProvider).valueOrNull;
    final speed = ref.read(speedProvider).valueOrNull ?? 1.0;
    final timer = ref.read(sleepTimerLabelProvider);
    final picked = await showPlayerMenu<_More>(context, [
      if (fit.volume && fit.slider == 0)
        PopupMenuItem(
          enabled: false,
          height: 44,
          child: Row(
            children: [
              Icon(
                Icons.volume_up_rounded,
                size: 16,
                color: context.sk.textMuted,
                semanticLabel: 'Volume',
              ),
              const SizedBox(
                width: 168,
                height: 36,
                child: PlayerVolumeSlider(),
              ),
            ],
          ),
        ),
      if (!fit.speed)
        playerMenuItem(context, _More.speed, 'Speed · ${speedLabel(speed)}'),
      if (!fit.sleep)
        playerMenuItem(
          context,
          _More.sleep,
          timer == null ? 'Sleep timer' : 'Sleep timer · $timer',
          selected: timer != null,
        ),
      if (!fit.shuffleRepeat) ...[
        playerMenuItem(
          context,
          _More.shuffle,
          'Shuffle',
          selected: queue?.shuffleEnabled ?? false,
        ),
        playerMenuItem(
          context,
          _More.repeat,
          switch (queue?.repeatMode ?? RepeatMode.none) {
            RepeatMode.none => 'Repeat off',
            RepeatMode.all => 'Repeat all',
            RepeatMode.one => 'Repeat one',
          },
          selected: (queue?.repeatMode ?? RepeatMode.none) != RepeatMode.none,
        ),
      ],
    ]);
    if (picked == null || !context.mounted) return;
    switch (picked) {
      case _More.speed:
        await openSpeedMenu(context, ref);
      case _More.sleep:
        await openSleepMenu(context, ref);
      case _More.shuffle:
        svc.toggleShuffle();
      case _More.repeat:
        svc.cycleRepeat();
    }
  }
}

/// The volume slider, in the bar or (when it does not fit) in the menu.
class PlayerVolumeSlider extends ConsumerWidget {
  const PlayerVolumeSlider({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeProvider).valueOrNull ?? 1.0;
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
      ),
      child: Slider(
        value: volume.clamp(0.0, 1.0),
        semanticFormatterCallback: (v) => 'Volume ${(v * 100).round()}%',
        onChanged: ref.read(audioPlayerServiceProvider).setVolume,
      ),
    );
  }
}
