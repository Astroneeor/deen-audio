import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/models/playlist.dart';
import '../../../core/models/track.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../library/providers/favourite_providers.dart';
import '../data/playlist_repository.dart';

/// Repository for playlists and their entries (sync-stamped writes).
final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (ref) => PlaylistRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncStamperProvider),
  ),
);

/// Live playlists, sorted by name, each with its entries.
final playlistsProvider = StreamProvider<List<Playlist>>(
  (ref) => ref.watch(playlistRepositoryProvider).watchPlaylists(),
);

/// The playlist open on the Playlists screen (null: the first one).
final selectedPlaylistIdProvider = StateProvider<String?>((ref) => null);

/// The playlist the Playlists screen shows: the selected one if it still
/// exists, else the first, else null.
final openPlaylistProvider = Provider<Playlist?>((ref) {
  final lists = ref.watch(playlistsProvider).valueOrNull ?? const [];
  if (lists.isEmpty) return null;
  final id = ref.watch(selectedPlaylistIdProvider);
  return lists.firstWhere((p) => p.id == id, orElse: () => lists.first);
});

/// Whether the open playlist shows as a page: in the compact (phone)
/// layout it then covers the list of playlists; a desktop window shows
/// both either way.
final playlistPageOpenProvider = StateProvider<bool>((ref) => false);

/// The location the Playlists tab's state asks for: `/playlists/<id>` while
/// a playlist's page is open, else the tab itself.
final playlistsLocationProvider = Provider<String>((ref) {
  final open = ref.watch(openPlaylistProvider);
  return ref.watch(playlistPageOpenProvider) && open != null
      ? AppRoutes.pageOf(AppRoutes.playlists, open.id)
      : AppRoutes.playlists;
});

/// Opens a playlist's page and goes back to the list.
class PlaylistPages {
  PlaylistPages(this._ref);

  final Ref _ref;

  void open(String id) {
    _ref.read(selectedPlaylistIdProvider.notifier).state = id;
    _ref.read(playlistPageOpenProvider.notifier).state = true;
  }

  void close() => _ref.read(playlistPageOpenProvider.notifier).state = false;
}

/// Provides [PlaylistPages].
final playlistPagesProvider = Provider<PlaylistPages>(PlaylistPages.new);

/// One playlist entry with its library track (null when the track is no
/// longer in the library, e.g. its file was removed).
typedef PlaylistEntry = ({PlaylistItem item, Track? track});

/// The entries of the open playlist, resolved against the library.
final openPlaylistEntriesProvider = Provider<List<PlaylistEntry>>((ref) {
  final p = ref.watch(openPlaylistProvider);
  if (p == null) return const [];
  final tracks = ref.watch(libraryTracksProvider).valueOrNull ?? const [];
  final byKey = {for (final t in tracks) t.trackKey: t};
  return [for (final i in p.items) (item: i, track: byKey[i.trackKey])];
});
