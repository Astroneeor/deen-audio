import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/utils/duration_formatter.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../library/ui/track_list_tile.dart';
import '../data/playlist_repository.dart';
import '../providers/playlist_providers.dart';
import 'add_tracks_dialog.dart';
import 'playlist_actions.dart';
import 'playlist_detail_parts.dart';

export 'playlist_actions.dart' show confirmDeletePlaylist;

/// The open playlist: name, play, rename / delete, add tracks, and its
/// entries, which can be dragged into a new order or removed. In the
/// compact (phone) layout the name, back and the rename / delete menu are
/// in the top bar; here are the count, Play and Add tracks.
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
    final summary = Text(
      total > 0
          ? '$count · ${formatDuration(Duration(milliseconds: total))}'
          : count,
      style: TextStyle(color: sk.textMuted, fontSize: 13),
    );
    final play = ElevatedButton.icon(
      onPressed: playable.isEmpty ? null : () => svc.playQueue(playable),
      icon: const Icon(Icons.play_arrow_rounded, size: 18),
      label: const Text('Play'),
    );
    final add = OutlinedButton.icon(
      onPressed: () => showAddTracksDialog(context, playlist),
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Add tracks'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.isCompact)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                summary,
                const SizedBox(height: SakinaShape.space2),
                Row(
                  children: [
                    Expanded(child: play),
                    const SizedBox(width: SakinaShape.space2),
                    Expanded(child: add),
                  ],
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 24, 16, 16),
            child: LayoutBuilder(
              builder: (context, box) {
                final name = Expanded(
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
                      summary,
                    ],
                  ),
                );
                final menu = PlaylistMoreMenu(playlist: playlist);
                // A narrow pane (a tablet): the buttons go under the name.
                if (box.maxWidth < 480) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [name, menu]),
                      const SizedBox(height: SakinaShape.space3),
                      Wrap(
                        spacing: SakinaShape.space2,
                        runSpacing: SakinaShape.space2,
                        children: [play, add],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    name,
                    play,
                    const SizedBox(width: SakinaShape.space2),
                    add,
                    menu,
                  ],
                );
              },
            ),
          ),
        Divider(height: 1, color: sk.rule),
        Expanded(
          child: entries.isEmpty
              ? EmptyPlaylist(playlist: playlist)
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
                        ? UnavailableEntry(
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
                              child: const PlaylistDragHandle(),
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
