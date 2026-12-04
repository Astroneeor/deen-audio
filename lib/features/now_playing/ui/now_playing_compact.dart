import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_providers.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/compact/compact_top_bar.dart';
import '../../../shared/widgets/sakina_glow.dart';
import '../../../shared/widgets/sakina_label.dart';
import '../../library/ui/player_bar_controls.dart';
import '../../library/ui/player_bar_extras.dart';
import '../../library/ui/player_bar_menus.dart';
import '../../library/ui/player_bar_notice.dart';
import '../../library/ui/player_bar_overflow.dart';
import '../../library/ui/player_bar_seek.dart';
import '../../library/ui/queue/queue_panel_host.dart';
import '../providers/now_playing_providers.dart';
import 'follow_along_pane.dart';
import 'now_playing_view.dart';

/// Now playing in a portrait phone window (320 px wide and up), full screen:
/// the surah name (or title) as the hero, the recited ayah when there is
/// follow-along and room for it, then a large seek bar, the transport, and
/// speed, sleep timer, shuffle, repeat and the queue (a bottom sheet).
/// Volume shows only where the app can set it.
class NowPlayingCompact extends ConsumerWidget {
  const NowPlayingCompact({super.key, required this.np, required this.onClose});

  final NowPlaying? np;
  final VoidCallback onClose;

  /// Least height of the area above the controls in which follow-along is
  /// shown under the hero.
  static const double followMinHeight = 330;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeControlSupportedProvider);
    final np = this.np;
    const side = EdgeInsets.symmetric(horizontal: SakinaShape.space4);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: SakinaShape.space1),
            child: Row(
              children: [
                CompactIconButton(
                  tooltip: 'Close now playing',
                  icon: Icons.keyboard_arrow_down,
                  iconSize: 28,
                  onPressed: onClose,
                ),
                const Expanded(
                  child: Center(child: SakinaLabel('Now playing')),
                ),
                const SizedBox(width: compactTapTarget),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: side,
              child: np == null ? const SizedBox.shrink() : _Stage(np: np),
            ),
          ),
          const PlayerBarNotice(
            padding: EdgeInsets.fromLTRB(
              SakinaShape.space4,
              0,
              SakinaShape.space4,
              SakinaShape.space1,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: SakinaShape.space2),
            child: PlayerBarSeek(large: true),
          ),
          const SizedBox(height: SakinaShape.space1),
          const PlayerBarTransport(large: true),
          const SizedBox(height: SakinaShape.space2),
          const Padding(
            padding: side,
            // Scales down rather than overflow with very large text.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: SakinaShape.space2,
                children: [
                  SpeedButton(size: compactTapTarget),
                  SleepTimerButton(size: compactTapTarget),
                  ShuffleButton(size: compactTapTarget),
                  RepeatButton(size: compactTapTarget),
                  QueueToggleButton(size: compactTapTarget),
                ],
              ),
            ),
          ),
          if (volume)
            const Padding(
              padding: side,
              child: Row(
                children: [
                  MuteButton(size: compactTapTarget),
                  Expanded(
                    child: SizedBox(
                      height: compactTapTarget,
                      child: PlayerVolumeSlider(),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: SakinaShape.space2),
        ],
      ),
    );
  }
}

/// What is playing: the hero and names, and under them the recited ayah
/// when the window is tall enough. In a short window the names alone are
/// centred (and scroll if large text makes them taller than the room).
class _Stage extends StatelessWidget {
  const _Stage({required this.np});

  final NowPlaying np;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final names = _Names(np: np);
        if (np.follow != null &&
            box.maxHeight >= NowPlayingCompact.followMinHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              names,
              const SizedBox(height: SakinaShape.space4),
              Expanded(child: FollowAlongPane(follow: np.follow)),
            ],
          );
        }
        return Center(child: SingleChildScrollView(child: names));
      },
    );
  }
}

class _Names extends StatelessWidget {
  const _Names({required this.np});

  final NowPlaying np;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final s = np.surah;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (s != null) ...[
          // A long name scales down instead of wrapping.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SakinaGlowText(
              s.name,
              strength: 0.55,
              textDirection: TextDirection.rtl,
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.quranText,
                fontSize: 64,
                height: 1.25,
                color: sk.accentText,
              ),
            ),
          ),
          // The Quran face hangs its tails (ق ر ة) well under the line:
          // room for them, so they do not run into the name below.
          const SizedBox(height: SakinaShape.space6),
          Text(
            s.englishName,
            textAlign: TextAlign.center,
            style: context.display(SakinaType.xl),
          ),
          const SizedBox(height: SakinaShape.space1),
          Text(
            s.englishNameTranslation,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: SakinaType.sm, color: sk.textMuted),
          ),
        ] else
          Text(
            np.title,
            textAlign: TextAlign.center,
            style: context.display(SakinaType.xl, color: sk.accentText),
          ),
        const SizedBox(height: SakinaShape.space3),
        SakinaLabel(
          np.artist ?? nowPlayingKind(np.type),
          color: sk.accentText,
          maxLines: 2,
          textAlign: TextAlign.center,
        ),
        if (s != null) ...[
          const SizedBox(height: SakinaShape.space2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SakinaLabel(
              'Surah ${s.number} · ${s.revelationType} · '
              '${s.numberOfAyahs} ayahs',
              color: sk.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
