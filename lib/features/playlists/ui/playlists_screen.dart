import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/playlist.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../providers/playlist_providers.dart';
import 'playlist_detail.dart';
import 'playlist_name_dialog.dart';

/// Playlists: the user's playlists on the left, the open one on the right.
class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(playlistsProvider);
    final open = ref.watch(openPlaylistProvider);
    final sk = context.sk;
    return Row(
      children: [
        SizedBox(
          width: 260,
          child: ColoredBox(
            color: sk.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 8, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Playlists', style: context.display(18)),
                      ),
                      IconButton(
                        tooltip: 'New playlist',
                        icon: const Icon(Icons.add, size: 20),
                        color: sk.accentText,
                        onPressed: () => createPlaylist(context, ref),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: sk.rule),
                Expanded(
                  child: lists.when(
                    skipLoadingOnReload: true,
                    data: (l) => ListView.builder(
                      itemCount: l.length,
                      itemExtent: 56,
                      itemBuilder: (_, i) => _PlaylistTile(
                        key: ValueKey(l[i].id),
                        playlist: l[i],
                        selected: l[i].id == open?.id,
                      ),
                    ),
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: ShimmerBox(width: double.infinity, height: 14),
                    ),
                    error: (e, _) => Text('$e'),
                  ),
                ),
              ],
            ),
          ),
        ),
        VerticalDivider(width: 1, color: sk.rule),
        Expanded(
          child: open == null
              ? _NoPlaylists(loading: lists.isLoading)
              : PlaylistDetail(key: ValueKey(open.id), playlist: open),
        ),
      ],
    );
  }
}

/// Asks for a name, creates the playlist and opens it.
Future<void> createPlaylist(BuildContext context, WidgetRef ref) async {
  final name = await showPlaylistNameDialog(context, title: 'New playlist');
  if (name == null) return;
  final id = await ref.read(playlistRepositoryProvider).create(name);
  ref.read(selectedPlaylistIdProvider.notifier).state = id;
}

/// Asks for a new name for [p] and stores it.
Future<void> renamePlaylist(
  BuildContext context,
  WidgetRef ref,
  Playlist p,
) async {
  final name = await showPlaylistNameDialog(
    context,
    title: 'Rename playlist',
    initial: p.name,
    action: 'Rename',
  );
  if (name != null)
    await ref.read(playlistRepositoryProvider).rename(p.id, name);
}

class _PlaylistTile extends ConsumerWidget {
  const _PlaylistTile({
    super.key,
    required this.playlist,
    required this.selected,
  });

  final Playlist playlist;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final n = playlist.items.length;
    return ContextMenuRegion(
      actions: () => [
        ContextMenuAction(
          label: 'Rename…',
          icon: Icons.edit_outlined,
          onSelected: () => renamePlaylist(context, ref, playlist),
        ),
        ContextMenuAction(
          label: 'Delete',
          icon: Icons.delete_outline,
          onSelected: () => confirmDeletePlaylist(context, ref, playlist),
        ),
      ],
      child: Material(
        color: selected ? sk.raised : Colors.transparent,
        child: InkWell(
          onTap: () =>
              ref.read(selectedPlaylistIdProvider.notifier).state = playlist.id,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: selected ? sk.brass : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: Row(
              children: [
                Icon(
                  Icons.queue_music_outlined,
                  size: 18,
                  color: selected ? sk.brassText : sk.textMuted,
                ),
                const SizedBox(width: SakinaShape.space3),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playlist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected ? sk.brassText : sk.text,
                        ),
                      ),
                      Text(
                        n == 1 ? '1 track' : '$n tracks',
                        style: TextStyle(fontSize: 12, color: sk.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoPlaylists extends ConsumerWidget {
  const _NoPlaylists({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (loading) return const SizedBox.shrink();
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.queue_music_outlined, size: 48, color: context.sk.brass),
          const SizedBox(height: SakinaShape.space4),
          Text('No playlists yet', style: context.display(22)),
          const SizedBox(height: SakinaShape.space2),
          Text(
            'Gather recitations, adhkar and nasheeds into your own order.',
            style: TextStyle(color: context.sk.textMuted, fontSize: 13),
          ),
          const SizedBox(height: SakinaShape.space5),
          ElevatedButton.icon(
            onPressed: () => createPlaylist(context, ref),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New playlist'),
          ),
        ],
      ),
    );
  }
}
