import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_player_service.dart';
import '../../core/theme/sakina_tokens.dart';

/// Mini player for the collapsed sidebar rail: artwork placeholder (with the
/// track as its tooltip) and play / pause inside a thin progress ring.
/// Hidden while nothing is loaded. Only [MiniProgressRing] follows the
/// position stream, so the position ticks repaint that ring alone.
class SidebarMiniPlayer extends ConsumerWidget {
  const SidebarMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider).valueOrNull;
    if (track == null) return const SizedBox.shrink();
    final playing = ref.watch(
      playbackStateProvider.select((s) => s.valueOrNull?.playing ?? false),
    );
    final sk = context.sk;
    final artist = track.artist;
    final label = playing ? 'Pause' : 'Play';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SakinaShape.space3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: artist == null || artist.isEmpty
                ? track.title
                : '${track.title}\n$artist',
            preferBelow: false,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: sk.raised,
                borderRadius: SakinaShape.radius,
                border: Border.all(color: sk.rule),
              ),
              child: Icon(Icons.music_note, size: 20, color: sk.accentText),
            ),
          ),
          const SizedBox(height: SakinaShape.space2),
          SizedBox.square(
            dimension: 44,
            child: Stack(
              children: [
                const Positioned.fill(child: MiniProgressRing()),
                Center(
                  child: IconButton(
                    tooltip: label,
                    iconSize: 20,
                    color: sk.text,
                    hoverColor: sk.raised,
                    focusColor: sk.raised,
                    onPressed: () {
                      final svc = ref.read(audioPlayerServiceProvider);
                      playing ? svc.pause() : svc.resume();
                    },
                    icon: Icon(
                      playing ? Icons.pause : Icons.play_arrow,
                      semanticLabel: label,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin ring showing how far through the current track playback is.
class MiniProgressRing extends ConsumerWidget {
  const MiniProgressRing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    final progress = duration.inMilliseconds <= 0
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    return RepaintBoundary(
      child: CustomPaint(
        painter: MiniRingPainter(
          progress: progress,
          track: context.sk.rule,
          fill: context.sk.accentText,
        ),
      ),
    );
  }
}

class MiniRingPainter extends CustomPainter {
  MiniRingPainter({
    required this.progress,
    required this.track,
    required this.fill,
  });

  final double progress;
  final Color track;
  final Color fill;

  static const stroke = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(MiniRingPainter old) =>
      old.progress != progress || old.track != track || old.fill != fill;
}
