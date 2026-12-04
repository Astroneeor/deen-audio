import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/utils/duration_formatter.dart';

/// Keeps the seek slider where the user let go until the player reports a
/// position near it, so the thumb does not snap back to the old position
/// for a moment after a drag.
class SeekHold {
  /// How near the reported position must come to release the hold.
  static const near = Duration(milliseconds: 1200);

  /// Released after this long anyway (a seek the player refused).
  static const timeout = Duration(seconds: 2);

  Duration? target;

  /// The position to show for a [reported] one; clears the hold once the
  /// player has caught up.
  Duration show(Duration reported) {
    final t = target;
    if (t == null) return reported;
    if ((reported - t).abs() <= near) {
      target = null;
      return reported;
    }
    return t;
  }
}

/// Elapsed time, seek slider and duration: the only part of the player bar
/// that rebuilds on every position tick, behind its own repaint boundary.
class PlayerBarSeek extends ConsumerStatefulWidget {
  const PlayerBarSeek({super.key, this.large = false});

  /// A thicker track and a thumb big enough for a finger, with the times
  /// under the slider: the compact now-playing view.
  final bool large;

  @override
  ConsumerState<PlayerBarSeek> createState() => _PlayerBarSeekState();
}

class _PlayerBarSeekState extends ConsumerState<PlayerBarSeek> {
  /// 0–1 while the thumb is being dragged.
  double? _drag;
  final _hold = SeekHold();
  Timer? _holdTimeout;

  @override
  void dispose() {
    _holdTimeout?.cancel();
    super.dispose();
  }

  void _release(double v, Duration duration) {
    final target = Duration(
      milliseconds: (v * duration.inMilliseconds).round(),
    );
    setState(() {
      _drag = null;
      _hold.target = target;
    });
    _holdTimeout?.cancel();
    _holdTimeout = Timer(SeekHold.timeout, () {
      if (mounted) setState(() => _hold.target = null);
    });
    ref.read(audioPlayerServiceProvider).seek(target);
  }

  @override
  Widget build(BuildContext context) {
    final hasTrack = ref.watch(
      currentTrackProvider.select((t) => t.valueOrNull != null),
    );
    final reported = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    final maxMs = duration.inMilliseconds;
    final shown = _drag != null
        ? Duration(milliseconds: (_drag! * maxMs).round())
        : _hold.show(reported);
    final value = maxMs > 0
        ? (_drag ?? shown.inMilliseconds / maxMs).clamp(0.0, 1.0)
        : 0.0;
    final time = TextStyle(
      color: context.sk.textMuted,
      fontSize: widget.large ? SakinaType.xs : 10,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final large = widget.large;
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: large ? 4 : 2,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: large ? 8 : 5),
        overlayShape: RoundSliderOverlayShape(overlayRadius: large ? 22 : 12),
      ),
      child: Slider(
        value: value,
        semanticFormatterCallback: (_) => formatDuration(shown),
        onChanged: hasTrack && maxMs > 0
            ? (v) => setState(() => _drag = v)
            : null,
        onChangeEnd: hasTrack && maxMs > 0
            ? (v) => _release(v, duration)
            : null,
      ),
    );
    final from = Text(formatDuration(shown), style: time);
    final to = Text(formatDuration(duration), style: time);

    return RepaintBoundary(
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                slider,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SakinaShape.space2,
                  ),
                  child: Row(children: [from, const Spacer(), to]),
                ),
              ],
            )
          : Row(
              children: [
                from,
                Expanded(child: slider),
                to,
              ],
            ),
    );
  }
}
