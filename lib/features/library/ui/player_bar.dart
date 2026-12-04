import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../now_playing/ui/now_playing_layer.dart';
import 'player_bar_controls.dart';
import 'player_bar_extras.dart';
import 'player_bar_notice.dart';

/// Persistent bottom player bar shown on every screen via [AppScaffold].
///
/// Watches nothing itself: track info, the transport buttons, the seek row
/// and the extras each watch only what they show, so a position tick
/// repaints the seek row alone.
class PlayerBar extends StatelessWidget {
  const PlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.sk.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(height: 1, thickness: 1, color: context.sk.rule),
          const PlayerBarNotice(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                // ── Left: track info, opens the now-playing view ────────────
                Expanded(
                  flex: 3,
                  child: NowPlayingOpener(
                    child: Consumer(
                      builder: (context, ref, _) => PlayerTrackInfo(
                        track: ref.watch(currentTrackProvider).valueOrNull,
                      ),
                    ),
                  ),
                ),

                // ── Centre: controls + seek ───────────────────────────────────
                const Expanded(flex: 5, child: PlayerBarControls()),

                // ── Right: speed / sleep / shuffle / repeat / volume ─────────
                const Expanded(flex: 4, child: PlayerBarExtras()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Left panel: album art + track title/artist ────────────────────────────────

/// Artwork placeholder, title and artist of [track] (also the compact mini
/// player's left side).
class PlayerTrackInfo extends StatelessWidget {
  final MediaItem? track;
  const PlayerTrackInfo({super.key, this.track});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: context.sk.raised,
            borderRadius: SakinaShape.radius,
          ),
          child: Icon(Icons.music_note, color: context.sk.textMuted, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                track?.title ?? 'No track playing',
                style: TextStyle(
                  color: context.sk.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (track?.artist != null)
                Text(
                  track!.artist!,
                  style: TextStyle(color: context.sk.textMuted, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
