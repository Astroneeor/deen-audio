import 'package:flutter/material.dart';

import '../../../core/models/playlist.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../library/ui/track_list_tile.dart';
import 'add_tracks_dialog.dart';

/// The grip a playlist entry is dragged by (a finger-sized one on a phone).
class PlaylistDragHandle extends StatelessWidget {
  const PlaylistDragHandle({super.key});

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grab,
    child: Padding(
      padding: EdgeInsets.all(context.isCompact ? 13 : 8),
      child: Icon(
        Icons.drag_indicator_rounded,
        size: 18,
        color: context.sk.textMuted,
        semanticLabel: 'Drag to reorder',
      ),
    ),
  );
}

/// A playlist entry whose track is no longer in the Library.
class UnavailableEntry extends StatelessWidget {
  const UnavailableEntry({super.key, required this.onRemove});

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return SizedBox(
      height: TrackListTile.height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Icon(Icons.music_off_outlined, size: 18, color: sk.textMuted),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Not in the Library any more',
                style: TextStyle(color: sk.textMuted, fontSize: 13),
              ),
            ),
            IconButton(
              tooltip: 'Remove from playlist',
              icon: const Icon(Icons.close_rounded, size: 16),
              color: sk.textMuted,
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown in a playlist that has no entries yet.
class EmptyPlaylist extends StatelessWidget {
  const EmptyPlaylist({super.key, required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? SakinaShape.space4 : 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('This playlist is empty', style: context.display(20)),
            const SizedBox(height: SakinaShape.space2),
            Text(
              compact
                  ? 'Add tracks here, or open any track\'s menu and choose '
                        '"Add to playlist".'
                  : 'Add tracks here, or right-click any track and choose '
                        '"Add to playlist".',
              textAlign: compact ? TextAlign.center : null,
              style: TextStyle(color: context.sk.textMuted, fontSize: 13),
            ),
            const SizedBox(height: SakinaShape.space5),
            OutlinedButton.icon(
              onPressed: () => showAddTracksDialog(context, playlist),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add tracks'),
            ),
          ],
        ),
      ),
    );
  }
}
