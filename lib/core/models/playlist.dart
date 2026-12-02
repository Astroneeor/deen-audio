/// A user playlist (plain model; stored as `playlists` + `playlist_items`).
class Playlist {
  /// UUID of the `playlists` row (sync-ready id).
  String id = '';

  late String name;

  /// Live entries, in playback order. A track may appear more than once.
  List<PlaylistItem> items = [];

  /// Track keys (see `Track.trackKey`), in playback order.
  List<String> get trackKeys => [for (final i in items) i.trackKey];

  DateTime createdAt = DateTime.now().toUtc();
}

/// One entry of a [Playlist] (a `playlist_items` row).
class PlaylistItem {
  const PlaylistItem({required this.id, required this.trackKey});

  /// UUID of the `playlist_items` row.
  final String id;

  final String trackKey;
}
