import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import 'player_bar_seek.dart';
import 'player_button.dart';

/// Centre panel: previous / play-pause / next above the seek row. Only the
/// seek row ([PlayerBarSeek]) watches the position; the buttons rebuild
/// only when what they show changes.
class PlayerBarControls extends StatelessWidget {
  const PlayerBarControls({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerBarTransport(),
        SizedBox(height: SakinaShape.space1),
        PlayerBarSeek(),
      ],
    );
  }
}

/// Previous, play / pause and next.
class PlayerBarTransport extends ConsumerWidget {
  const PlayerBarTransport({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasTrack = ref.watch(
      currentTrackProvider.select((t) => t.valueOrNull != null),
    );
    final playing = ref.watch(
      playbackStateProvider.select((s) => s.valueOrNull?.playing ?? false),
    );
    final loading = ref.watch(
      playbackStateProvider.select(
        (s) => switch (s.valueOrNull?.processingState) {
          AudioProcessingState.loading ||
          AudioProcessingState.buffering => true,
          _ => false,
        },
      ),
    );
    final hasNext = ref.watch(
      queueStateProvider.select((q) => q.valueOrNull?.hasNext ?? false),
    );
    final svc = ref.read(audioPlayerServiceProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PlayerButton(
          tooltip: 'Previous (P)',
          icon: Icons.skip_previous_rounded,
          iconSize: 22,
          onPressed: hasTrack ? svc.skipPrevious : null,
        ),
        const SizedBox(width: SakinaShape.space2),
        PlayerButton(
          tooltip: playing ? 'Pause (Space)' : 'Play (Space)',
          filled: true,
          size: 38,
          iconSize: 22,
          onPressed: hasTrack ? svc.togglePlay : null,
          // A loading track dims its icon; no spinner.
          child: AnimatedOpacity(
            opacity: loading ? 0.55 : 1,
            duration: SakinaShape.fade,
            curve: SakinaShape.ease,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: SakinaShape.space2),
        PlayerButton(
          tooltip: 'Next (N)',
          icon: Icons.skip_next_rounded,
          iconSize: 22,
          onPressed: hasNext ? svc.skipNext : null,
        ),
      ],
    );
  }
}
