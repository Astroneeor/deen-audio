import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/surah.dart';
import '../../../shared/widgets/context_menu.dart';
import '../../library/providers/library_providers.dart';
import '../../recitation/data/recitation_finder.dart';
import '../../recitation/providers/reciter_providers.dart';

/// Context-menu actions of a surah in the surah list: open it, and play,
/// play next or queue its recitation by the active reciter (disabled when
/// that reciter's recitation of it is not in the Library).
List<ContextMenuAction> surahMenuActions(
  BuildContext context,
  WidgetRef ref,
  Surah surah, {
  required VoidCallback onOpen,
}) {
  final reciter = ref.read(activeReciterProvider);
  final tracks = ref.read(tracksStreamProvider).valueOrNull ?? const [];
  final rec = reciter == null
      ? null
      : findRecitation(
          tracks: tracks,
          catalog: null,
          reciter: reciter,
          surah: surah.number,
        );
  final track = rec?.track;
  final svc = ref.read(audioPlayerServiceProvider);
  final messenger = ScaffoldMessenger.maybeOf(context);
  void told(String text) =>
      messenger?.showSnackBar(SnackBar(content: Text(text)));
  return [
    ContextMenuAction(
      label: 'Open',
      icon: Icons.menu_book_outlined,
      onSelected: onOpen,
    ),
    ContextMenuAction(
      label: 'Play recitation',
      icon: Icons.play_arrow_rounded,
      dividerBefore: true,
      onSelected: track == null
          ? null
          : () {
              onOpen();
              svc.playQueue(rec!.queue, startIndex: rec.index);
            },
    ),
    ContextMenuAction(
      label: 'Play next',
      icon: Icons.playlist_play_rounded,
      onSelected: track == null
          ? null
          : () {
              svc.playNext(track);
              told('Playing next: ${track.title}');
            },
    ),
    ContextMenuAction(
      label: 'Add to queue',
      icon: Icons.queue_music_rounded,
      onSelected: track == null
          ? null
          : () {
              svc.addToQueue(track);
              told('Added to queue: ${track.title}');
            },
    ),
  ];
}
