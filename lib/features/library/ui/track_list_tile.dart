import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/utils/duration_formatter.dart';
import '../../../shared/widgets/context_menu.dart';
import '../providers/favourite_providers.dart';
import '../providers/library_providers.dart';
import 'track_menu.dart';

/// A single row in a track list, exactly [height] tall (lists use it as
/// `itemExtent`), with a hairline under it from the title onwards.
///
/// [queue]  — the full filtered list, so tapping plays the surrounding context.
/// [index]  — position of [track] within [queue].
///
/// Right-click or long-press opens the track menu (play next, add to queue,
/// add to playlist, favourite); so does Shift+F10 when the row has focus.
/// In the compact (phone) layout the row ends in a menu button for it, in
/// place of the heart (a favourite shows a small one; the toggle is in the
/// menu).
class TrackListTile extends ConsumerWidget {
  final Track track;
  final List<Track> queue;
  final int index;

  /// Extra menu rows (e.g. "Remove from playlist").
  final List<ContextMenuAction> extraActions;

  /// Shown after the heart (e.g. a playlist's drag handle).
  final Widget? trailing;

  static const double height = 64;

  const TrackListTile({
    super.key,
    required this.track,
    required this.queue,
    required this.index,
    this.extraActions = const [],
    this.trailing,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only rebuilds when this row starts or stops being the current track.
    // MediaItem.id is set to filePath in DeenAudioHandler._toMediaItem().
    final isActive = ref.watch(
      currentTrackProvider.select((v) => v.valueOrNull?.id == track.filePath),
    );
    final sk = context.sk;
    final compact = context.isCompact;
    List<ContextMenuAction> menu() => trackMenuActions(
      context,
      ref,
      track,
      queue: queue,
      index: index,
      extra: extraActions,
    );

    return ContextMenuRegion(
      actions: menu,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: compact ? 62 : 72,
              right: 0,
              bottom: 0,
              child: Divider(height: 1, color: sk.rule),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => ref
                    .read(audioPlayerServiceProvider)
                    .playQueue(queue, startIndex: index),
                child: Padding(
                  padding: compact
                      ? const EdgeInsets.only(left: 12)
                      : const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _TypeIcon(type: track.type, isActive: isActive),
                      SizedBox(width: compact ? 12 : 14),
                      Expanded(
                        child: _Titles(track: track, isActive: isActive),
                      ),
                      if (track.duration > 0) ...[
                        const SizedBox(width: 12),
                        Text(
                          formatDuration(
                            Duration(milliseconds: track.duration),
                          ),
                          style: TextStyle(fontSize: 12, color: sk.textMuted),
                        ),
                      ],
                      if (compact) ...[
                        if (track.isFavorite)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.favorite,
                              size: 14,
                              color: sk.brassText,
                              semanticLabel: 'Favourite',
                            ),
                          ),
                        ContextMenuButton(actions: menu),
                      ] else ...[
                        const SizedBox(width: 4),
                        _Heart(track: track),
                      ],
                      ?trailing,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Titles extends StatelessWidget {
  const _Titles({required this.track, required this.isActive});

  final Track track;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            color: isActive ? sk.brassText : sk.text,
          ),
        ),
        if (track.artist != null) ...[
          const SizedBox(height: 2),
          Text(
            track.artist!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: sk.textMuted),
          ),
        ],
      ],
    );
  }
}

class _Heart extends ConsumerWidget {
  const _Heart({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = track.isFavorite;
    return IconButton(
      onPressed: () =>
          ref.read(pendingFavouritesProvider.notifier).toggle(track),
      icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
      color: fav ? context.sk.brassText : context.sk.textMuted,
      iconSize: 18,
      splashRadius: 16,
      tooltip: fav ? 'Remove favourite' : 'Add favourite',
    );
  }
}

class _TypeIcon extends StatelessWidget {
  final TrackType type;
  final bool isActive;

  const _TypeIcon({required this.type, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: isActive
            ? context.sk.brassText.withValues(alpha: 0.15)
            : context.sk.raised,
        borderRadius: SakinaShape.radius,
      ),
      child: Icon(
        isActive ? Icons.graphic_eq : type.icon,
        size: 18,
        color: isActive ? context.sk.nowMark : context.sk.textMuted,
      ),
    );
  }
}
