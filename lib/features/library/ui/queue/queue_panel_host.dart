import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/sakina_tokens.dart';
import '../player_button.dart';
import 'queue_panel.dart';

/// Whether the queue panel is open (toggled from the player bar).
final queuePanelOpenProvider = StateProvider<bool>((ref) => false);

/// Puts the queue panel at the right of the content area; it slides open
/// and closed over [SakinaShape.settle].
///
/// Where the content would keep at least [minContentWidth] beside it, the
/// panel pushes the content aside. In anything narrower it lies over the
/// content's right edge instead, so the screen underneath keeps its width.
class QueuePanelHost extends ConsumerWidget {
  const QueuePanelHost({super.key, required this.child});

  final Widget child;

  /// The least width the content keeps when the panel pushes it.
  static const double minContentWidth = 760;

  static const _contentKey = ValueKey('queue-host-content');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(QueuePanel.width, box.maxWidth);
        final push = box.maxWidth - width >= minContentWidth;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: open ? 1 : 0),
          duration: SakinaShape.settle,
          curve: SakinaShape.ease,
          builder: (context, t, panel) => Stack(
            children: [
              Positioned.fill(
                key: _contentKey,
                right: push ? width * t : 0,
                child: child,
              ),
              if (t > 0 && !push)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: width * t,
                  width: 18,
                  child: IgnorePointer(child: _EdgeShade(strength: t)),
                ),
              if (t > 0)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: width * t,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: width,
                      maxWidth: width,
                      child: panel,
                    ),
                  ),
                ),
            ],
          ),
          child: const QueuePanel(),
        );
      },
    );
  }
}

/// The soft shade the panel casts on the content it lies over.
class _EdgeShade extends StatelessWidget {
  const _EdgeShade({required this.strength});

  final double strength;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.22 * strength),
          ],
        ),
      ),
    );
  }
}

/// Player-bar button that opens and closes the queue panel.
class QueueToggleButton extends ConsumerWidget {
  const QueueToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return PlayerButton(
      tooltip: open ? 'Hide queue' : 'Queue',
      icon: Icons.queue_music_rounded,
      active: open,
      onPressed: () => ref.read(queuePanelOpenProvider.notifier).state = !open,
    );
  }
}
