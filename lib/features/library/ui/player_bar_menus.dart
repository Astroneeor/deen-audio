import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/sleep_timer.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/utils/duration_formatter.dart';
import 'player_button.dart';

/// Opens a menu of [items] above the widget of [context] (the player bar
/// sits at the bottom of the window).
Future<T?> showPlayerMenu<T>(
  BuildContext context,
  List<PopupMenuEntry<T>> items,
) {
  final box = context.findRenderObject()! as RenderBox;
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
  return showMenu<T>(
    context: context,
    color: context.sk.raised,
    shape: RoundedRectangleBorder(
      borderRadius: SakinaShape.radius,
      side: BorderSide(color: context.sk.rule),
    ),
    popUpAnimationStyle: const AnimationStyle(
      duration: SakinaShape.fade,
      curve: SakinaShape.ease,
    ),
    position: RelativeRect.fromRect(
      topLeft & box.size,
      Offset.zero & overlay.size,
    ),
    items: items,
  );
}

/// One row of a player-bar menu, with a tick when [selected].
PopupMenuItem<T> playerMenuItem<T>(
  BuildContext context,
  T? value,
  String label, {
  bool selected = false,
  VoidCallback? onTap,
}) => PopupMenuItem<T>(
  value: value,
  onTap: onTap,
  height: 36,
  child: Row(
    children: [
      SizedBox(
        width: 22,
        child: selected
            ? Icon(Icons.check_rounded, size: 16, color: context.sk.accentText)
            : null,
      ),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: context.sk.text, fontSize: 13),
        ),
      ),
    ],
  ),
);

/// "1×", "1.25×", "0.5×".
String speedLabel(double s) {
  final text = s.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return '$text×';
}

/// The speed menu (fine steps, then presets), opened above [anchor].
Future<void> openSpeedMenu(BuildContext anchor, WidgetRef ref) async {
  final speed = ref.read(speedProvider).valueOrNull ?? 1.0;
  final svc = ref.read(audioPlayerServiceProvider);
  final step = AudioPlayerService.speedStep;
  final picked = await showPlayerMenu<double>(anchor, [
    playerMenuItem(
      anchor,
      null,
      'Slower (−$step)',
      onTap: () => svc.changeSpeedBy(-step),
    ),
    playerMenuItem(
      anchor,
      null,
      'Faster (+$step)',
      onTap: () => svc.changeSpeedBy(step),
    ),
    const PopupMenuDivider(height: 8),
    for (final p in SpeedButton.presets)
      playerMenuItem(
        anchor,
        p,
        speedLabel(p),
        selected: (p - speed).abs() < 0.001,
      ),
  ]);
  if (picked != null) svc.setSpeed(picked);
}

/// What the sleep timer shows while it runs: the time left, or "End" when
/// it waits for the end of the track. Null while it is off.
final sleepTimerLabelProvider = Provider.autoDispose<String?>((ref) {
  if (ref.watch(sleepTimerProvider.select((t) => t.endOfTrack))) return 'End';
  final left = ref.watch(sleepTimeLeftProvider).valueOrNull;
  return left == null ? null : formatDuration(left);
});

const _endOfTrack = -1;
const _off = 0;

/// The sleep-timer menu, opened above [anchor].
Future<void> openSleepMenu(BuildContext anchor, WidgetRef ref) async {
  final timer = ref.read(sleepTimerProvider);
  final hasTrack = ref.read(currentTrackProvider).valueOrNull != null;
  final ctrl = ref.read(sleepTimerProvider.notifier);
  final picked = await showPlayerMenu<int>(anchor, [
    if (timer.active) playerMenuItem(anchor, _off, 'Turn off'),
    for (final m in SleepTimerController.presets)
      playerMenuItem(anchor, m, '$m minutes'),
    if (hasTrack)
      playerMenuItem(
        anchor,
        _endOfTrack,
        'End of current surah / track',
        selected: timer.endOfTrack,
      ),
  ]);
  switch (picked) {
    case null:
      return;
    case _off:
      ctrl.cancel();
    case _endOfTrack:
      ctrl.startEndOfTrack();
    default:
      ctrl.start(Duration(minutes: picked));
  }
}

/// Playback speed: shows the current speed, opens presets and fine steps.
class SpeedButton extends ConsumerWidget {
  const SpeedButton({super.key, this.size = 32});

  final double size;

  static const presets = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(speedProvider).valueOrNull ?? 1.0;
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: keyHint(ref, 'Playback speed', 'Shift+. / Shift+,'),
        size: size,
        active: (speed - 1.0).abs() > 0.001,
        onPressed: () => openSpeedMenu(context, ref),
        // Fixed width, so changing speed does not shift the row.
        child: SizedBox(
          width: 36,
          child: Text(speedLabel(speed), textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

/// Sleep timer: a moon that shows the time left while counting down.
class SleepTimerButton extends ConsumerWidget {
  const SleepTimerButton({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final label = ref.watch(sleepTimerLabelProvider);
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: timer.active ? 'Sleep timer on' : 'Sleep timer',
        size: size,
        active: timer.active,
        onPressed: () => openSleepMenu(context, ref),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bedtime_outlined, size: 17),
            if (label != null) ...[
              const SizedBox(width: SakinaShape.space1),
              Text(label),
            ],
          ],
        ),
      ),
    );
  }
}
