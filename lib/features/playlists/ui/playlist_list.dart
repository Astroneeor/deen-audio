import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/playlist.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../../shared/widgets/shimmer_box.dart';
import '../providers/playlist_providers.dart';
import 'playlist_actions.dart';

/// The user's playlists, one fixed-height row each; [selectedId] marks the
/// open one (a desktop window shows it beside the list).
class PlaylistList extends StatelessWidget {
  const PlaylistList({super.key, required this.lists, this.selectedId});

  final AsyncValue<List<Playlist>> lists;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return lists.when(
      skipLoadingOnReload: true,
      data: (l) => ListView.builder(
        itemCount: l.length,
        itemExtent: 56,
        itemBuilder: (_, i) => _PlaylistTile(
          key: ValueKey(l[i].id),
          playlist: l[i],
          selected: l[i].id == selectedId,
        ),
      ),
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: ShimmerBox(width: double.infinity, height: 14),
      ),
      error: (e, _) => Text('$e'),
    );
  }
}

/// One playlist: a tap opens it; rename and delete are in its context menu
/// (right-click or long-press), and behind a menu button on a phone.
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
    List<ContextMenuAction> actions() => [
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
    ];
    return ContextMenuRegion(
      actions: actions,
      child: Material(
        color: selected ? sk.raised : Colors.transparent,
        child: InkWell(
          onTap: () => ref.read(playlistPagesProvider).open(playlist.id),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: selected ? sk.brass : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            padding: EdgeInsets.only(
              left: 13,
              right: context.isCompact ? 0 : 13,
            ),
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
                if (context.isCompact) ContextMenuButton(actions: actions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown instead of a playlist when there is none yet.
class NoPlaylists extends ConsumerWidget {
  const NoPlaylists({super.key, required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (loading) return const SizedBox.shrink();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SakinaShape.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.queue_music_outlined, size: 48, color: context.sk.brass),
            const SizedBox(height: SakinaShape.space4),
            Text(
              'No playlists yet',
              textAlign: TextAlign.center,
              style: context.display(22),
            ),
            const SizedBox(height: SakinaShape.space2),
            Text(
              'Gather recitations, adhkar and nasheeds into your own order.',
              textAlign: TextAlign.center,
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
      ),
    );
  }
}
