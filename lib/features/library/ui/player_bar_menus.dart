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

PopupMenuItem<T> _item<T>(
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

/// Playback speed: shows the current speed, opens presets and fine steps.
class SpeedButton extends ConsumerWidget {
  const SpeedButton({super.key});

  static const presets = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(speedProvider).valueOrNull ?? 1.0;
    final svc = ref.read(audioPlayerServiceProvider);
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: 'Playback speed (Shift+. / Shift+,)',
        active: (speed - 1.0).abs() > 0.001,
        onPressed: () async {
          final step = AudioPlayerService.speedStep;
          final picked = await showPlayerMenu<double>(context, [
            _item(
              context,
              null,
              'Slower (−$step)',
              onTap: () => svc.changeSpeedBy(-step),
            ),
            _item(
              context,
              null,
              'Faster (+$step)',
              onTap: () => svc.changeSpeedBy(step),
            ),
            const PopupMenuDivider(height: 8),
            for (final p in presets)
              _item(
                context,
                p,
                speedLabel(p),
                selected: (p - speed).abs() < 0.001,
              ),
          ]);
          if (picked != null) svc.setSpeed(picked);
        },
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
  const SleepTimerButton({super.key});

  /// The end-of-track choice in the menu.
  static const _endOfTrack = -1;
  static const _off = 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final left = ref.watch(sleepTimeLeftProvider).valueOrNull;
    final hasTrack = ref.watch(
      currentTrackProvider.select((t) => t.valueOrNull != null),
    );
    final ctrl = ref.read(sleepTimerProvider.notifier);
    final label = timer.endOfTrack
        ? 'End'
        : left != null
        ? formatDuration(left)
        : null;
    return Builder(
      builder: (context) => PlayerButton(
        tooltip: timer.active ? 'Sleep timer on' : 'Sleep timer',
        active: timer.active,
        onPressed: () async {
          final picked = await showPlayerMenu<int>(context, [
            if (timer.active) _item(context, _off, 'Turn off'),
            for (final m in SleepTimerController.presets)
              _item(context, m, '$m minutes'),
            if (hasTrack)
              _item(
                context,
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
        },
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
