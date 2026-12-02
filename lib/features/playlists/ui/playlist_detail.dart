import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/utils/duration_formatter.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../downloads/ui/confirm_delete.dart';
import '../../library/ui/track_list_tile.dart';
import '../data/playlist_repository.dart';
import '../providers/playlist_providers.dart';
import 'add_tracks_dialog.dart';
import 'playlists_screen.dart';

/// Asks before deleting [p], then deletes it (soft, sync-ready).
Future<void> confirmDeletePlaylist(
  BuildContext context,
  WidgetRef ref,
  Playlist p,
) async {
  final ok = await confirmDelete(
    context,
    title: 'Delete playlist?',
    message: '"${p.name}" is removed. The tracks stay in your Library.',
  );
  if (ok) await ref.read(playlistRepositoryProvider).delete(p.id);
}

/// The open playlist: name, play, rename / delete, add tracks, and its
/// entries, which can be dragged into a new order or removed.
class PlaylistDetail extends ConsumerWidget {
  const PlaylistDetail({super.key, required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(openPlaylistEntriesProvider);
    final playable = [
      for (final e in entries)
        if (e.track != null) e.track!,
    ];
    final total = playable.fold(0, (s, t) => s + t.duration);
    PlaylistRepository repo() => ref.read(playlistRepositoryProvider);
    final svc = ref.read(audioPlayerServiceProvider);
    final sk = context.sk;
    final count = entries.length == 1 ? '1 track' : '${entries.length} tracks';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 24, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.display(SakinaType.xl),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      total > 0
                          ? '$count · ${formatDuration(Duration(milliseconds: total))}'
                          : count,
                      style: TextStyle(color: sk.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: playable.isEmpty
                    ? null
                    : () => svc.playQueue(playable),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Play'),
              ),
              const SizedBox(width: SakinaShape.space2),
              OutlinedButton.icon(
                onPressed: () => showAddTracksDialog(context, playlist),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add tracks'),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: 'More',
                icon: Icon(Icons.more_horiz, color: sk.textMuted),
                onSelected: (f) => f(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => renamePlaylist(context, ref, playlist),
                    child: const Text('Rename…'),
                  ),
                  PopupMenuItem(
                    value: () => confirmDeletePlaylist(context, ref, playlist),
                    child: const Text('Delete playlist'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Divider(height: 1, color: sk.rule),
        Expanded(
          child: entries.isEmpty
              ? _EmptyPlaylist(playlist: playlist)
              : ReorderableListView.builder(
                  itemCount: entries.length,
                  buildDefaultDragHandles: false,
                  onReorder: (from, to) {
                    if (to > from) to -= 1;
                    repo().move(playlist.id, from, to);
                  },
                  proxyDecorator: (child, _, __) =>
                      Material(color: sk.raised, child: child),
                  itemBuilder: (context, i) {
                    final e = entries[i];
                    final remove = ContextMenuAction(
                      label: 'Remove from playlist',
                      icon: Icons.remove_circle_outline,
                      dividerBefore: true,
                      onSelected: () => repo().removeItem(e.item.id),
                    );
                    final track = e.track;
                    return track == null
                        ? _Unavailable(
                            key: ValueKey(e.item.id),
                            onRemove: () => repo().removeItem(e.item.id),
                          )
                        : TrackListTile(
                            key: ValueKey(e.item.id),
                            track: track,
                            queue: playable,
                            index: _indexIn(playable, track),
                            extraActions: [remove],
                            trailing: ReorderableDragStartListener(
                              index: i,
                              child: const _Handle(),
                            ),
                          );
                  },
                ),
        ),
      ],
    );
  }

  static int _indexIn(List<Track> playable, Track t) =>
      playable.indexWhere((p) => identical(p, t));
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grab,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Icon(
        Icons.drag_indicator_rounded,
        size: 18,
        color: context.sk.textMuted,
        semanticLabel: 'Drag to reorder',
      ),
    ),
  );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({super.key, required this.onRemove});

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

class _EmptyPlaylist extends StatelessWidget {
  const _EmptyPlaylist({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('This playlist is empty', style: context.display(20)),
          const SizedBox(height: SakinaShape.space2),
          Text(
            'Add tracks here, or right-click any track and choose '
            '"Add to playlist".',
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
    );
  }
}
