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
/// Where the content would keep at least [minContentWidth] beside it (the
/// default window does), the panel pushes the content aside and stays until
/// it is closed. In anything narrower it lies over the content's right edge
/// like a drawer: the content keeps its width under a shade, and a click on
/// the shade (or Esc, see `ShellLayers`) closes the panel.
class QueuePanelHost extends ConsumerWidget {
  const QueuePanelHost({super.key, required this.child});

  final Widget child;

  /// The least width the content keeps when the panel pushes it. Every
  /// screen fits less than this (the minimum window leaves about 660).
  static const double minContentWidth = 720;

  /// Whether a content area [available] wide has room for the panel beside
  /// the content.
  static bool pushes(double available) =>
      available - QueuePanel.width >= minContentWidth;

  static const _contentKey = ValueKey('queue-host-content');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return LayoutBuilder(
      builder: (context, box) {
        final width = math.min(QueuePanel.width, box.maxWidth);
        final push = pushes(box.maxWidth);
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
                Positioned.fill(
                  right: width * t,
                  child: _Shade(
                    strength: t,
                    onTap: open
                        ? () =>
                              ref.read(queuePanelOpenProvider.notifier).state =
                                  false
                        : null,
                  ),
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

/// The shade over the content the panel lies on: it shows that the content
/// is out of reach for now, and a click on it closes the panel.
class _Shade extends StatelessWidget {
  const _Shade({required this.strength, required this.onTap});

  final double strength;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ColoredBox(color: Colors.black.withValues(alpha: 0.32 * strength)),
    );
  }
}

/// Player-bar button that opens and closes the queue panel.
class QueueToggleButton extends ConsumerWidget {
  const QueueToggleButton({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(queuePanelOpenProvider);
    return PlayerButton(
      tooltip: open ? 'Hide queue' : 'Queue',
      icon: Icons.queue_music_rounded,
      size: size,
      active: open,
      onPressed: () => ref.read(queuePanelOpenProvider.notifier).state = !open,
    );
  }
}
