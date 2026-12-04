import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../features/library/ui/player_bar.dart';
import '../../../features/library/ui/player_bar_notice.dart';
import '../../../features/now_playing/ui/now_playing_layer.dart';
import 'compact_top_bar.dart';

/// The compact layout's mini player, above the bottom navigation: a thin
/// progress line, the title and reciter (tap to open now playing), play /
/// pause and next. The calm playback-error line shows above it when there
/// is one. Takes no room while nothing is loaded.
///
/// Only [MiniProgressLine] follows the position stream.
class CompactMiniPlayer extends ConsumerWidget {
  const CompactMiniPlayer({super.key});

  /// Height of the bar itself (progress line included).
  static const double height = 60;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider).valueOrNull;
    final sk = context.sk;
    return Material(
      color: sk.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (track != null) const MiniProgressLine(),
          const PlayerBarNotice(
            padding: EdgeInsets.fromLTRB(
              SakinaShape.space4,
              SakinaShape.space2,
              SakinaShape.space4,
              SakinaShape.space2,
            ),
          ),
          if (track != null)
            SizedBox(
              height: height - MiniProgressLine.height,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: SakinaShape.space2,
                  right: SakinaShape.space1,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: NowPlayingOpener(
                        child: PlayerTrackInfo(track: track),
                      ),
                    ),
                    const _PlayPause(),
                    const _Next(),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlayPause extends ConsumerWidget {
  const _PlayPause();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      playbackStateProvider.select((s) => s.valueOrNull?.playing ?? false),
    );
    return CompactIconButton(
      tooltip: playing ? 'Pause' : 'Play',
      icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
      iconSize: 28,
      color: context.sk.text,
      onPressed: ref.read(audioPlayerServiceProvider).togglePlay,
    );
  }
}

class _Next extends ConsumerWidget {
  const _Next();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasNext = ref.watch(
      queueStateProvider.select((q) => q.valueOrNull?.hasNext ?? false),
    );
    return CompactIconButton(
      tooltip: 'Next',
      icon: Icons.skip_next_rounded,
      iconSize: 26,
      onPressed: hasNext ? ref.read(audioPlayerServiceProvider).skipNext : null,
    );
  }
}

/// How far through the track playback is: a 2 px line across the top of the
/// mini player, behind its own repaint boundary.
class MiniProgressLine extends ConsumerWidget {
  const MiniProgressLine({super.key});

  static const double height = SakinaShape.ruleStrong;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    final total = duration.inMilliseconds;
    final done = total > 0
        ? (position.inMilliseconds / total).clamp(0.0, 1.0)
        : 0.0;
    final sk = context.sk;
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: ColoredBox(
            color: sk.rule,
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: done,
              child: ColoredBox(color: sk.accentText),
            ),
          ),
        ),
      ),
    );
  }
}
