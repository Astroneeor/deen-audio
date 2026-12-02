import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/track.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../playlists/ui/add_to_playlist_dialog.dart';
import '../providers/favourite_providers.dart';

/// The context-menu actions of a track row: play (with its surrounding
/// [queue] when given), play next, add to queue, add to a playlist, and the
/// favourite toggle.
List<ContextMenuAction> trackMenuActions(
  BuildContext context,
  WidgetRef ref,
  Track track, {
  List<Track>? queue,
  int index = 0,
  List<ContextMenuAction> extra = const [],
}) {
  final svc = ref.read(audioPlayerServiceProvider);
  final favs = ref.read(pendingFavouritesProvider.notifier);
  final fav = favs.shown(track);
  final messenger = ScaffoldMessenger.maybeOf(context);
  void told(String text) =>
      messenger?.showSnackBar(SnackBar(content: Text(text)));
  return [
    ContextMenuAction(
      label: 'Play',
      icon: Icons.play_arrow_rounded,
      onSelected: () => queue == null
          ? svc.playTrack(track)
          : svc.playQueue(queue, startIndex: index),
    ),
    ContextMenuAction(
      label: 'Play next',
      icon: Icons.playlist_play_rounded,
      onSelected: () {
        svc.playNext(track);
        told('Playing next: ${track.title}');
      },
    ),
    ContextMenuAction(
      label: 'Add to queue',
      icon: Icons.queue_music_rounded,
      onSelected: () {
        svc.addToQueue(track);
        told('Added to queue: ${track.title}');
      },
    ),
    ContextMenuAction(
      label: 'Add to playlist…',
      icon: Icons.playlist_add_rounded,
      dividerBefore: true,
      onSelected: track.trackKey.isEmpty
          ? null
          : () => showAddToPlaylistDialog(context, [track]),
    ),
    ContextMenuAction(
      label: fav ? 'Remove from favourites' : 'Add to favourites',
      icon: fav ? Icons.favorite : Icons.favorite_border,
      onSelected: track.trackKey.isEmpty ? null : () => favs.toggle(track),
    ),
    ...extra,
  ];
}
