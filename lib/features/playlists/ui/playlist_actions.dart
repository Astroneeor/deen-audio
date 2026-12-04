import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/playlist.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../downloads/ui/confirm_delete.dart';
import '../providers/playlist_providers.dart';
import 'playlist_name_dialog.dart';

/// Asks for a name, creates the playlist and opens it.
Future<void> createPlaylist(BuildContext context, WidgetRef ref) async {
  final name = await showPlaylistNameDialog(context, title: 'New playlist');
  if (name == null) return;
  final id = await ref.read(playlistRepositoryProvider).create(name);
  ref.read(playlistPagesProvider).open(id);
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
  if (name != null) {
    await ref.read(playlistRepositoryProvider).rename(p.id, name);
  }
}

/// Asks before deleting [p], then deletes it (soft, sync-ready) and leaves
/// its page.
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
  if (!ok) return;
  await ref.read(playlistRepositoryProvider).delete(p.id);
  ref.read(playlistPagesProvider).close();
}

/// The open playlist's "More" menu: rename, delete.
class PlaylistMoreMenu extends ConsumerWidget {
  const PlaylistMoreMenu({super.key, required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      icon: Icon(Icons.more_horiz, color: context.sk.textMuted),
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
    );
  }
}
