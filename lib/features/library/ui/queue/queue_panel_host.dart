import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/sakina_tokens.dart';
import 'queue_panel.dart';

/// Whether the queue panel is open (toggled from the player bar).
final queuePanelOpenProvider = StateProvider<bool>((ref) => false);

/// Puts the queue panel to the right of the content area; it slides open
/// and closed over [SakinaShape.settle].
class QueuePanelHost extends ConsumerWidget {
  const QueuePanelHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return Row(
      children: [
        Expanded(child: child),
        TweenAnimationBuilder<double>(
          tween: Tween(end: open ? 1 : 0),
          duration: SakinaShape.settle,
          curve: SakinaShape.ease,
          builder: (context, t, panel) => t == 0
              ? const SizedBox.shrink()
              : SizedBox(
                  width: QueuePanel.width * t,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: QueuePanel.width,
                      maxWidth: QueuePanel.width,
                      child: panel,
                    ),
                  ),
                ),
          child: const QueuePanel(),
        ),
      ],
    );
  }
}

/// Player-bar button that opens and closes the queue panel.
class QueueToggleButton extends ConsumerWidget {
  const QueueToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return IconButton(
      onPressed: () => ref.read(queuePanelOpenProvider.notifier).state = !open,
      icon: const Icon(Icons.queue_music_rounded),
      color: open ? context.sk.accentText : context.sk.textMuted,
      iconSize: 18,
      splashRadius: 16,
      tooltip: open ? 'Hide queue' : 'Queue',
      isSelected: open,
    );
  }
}
