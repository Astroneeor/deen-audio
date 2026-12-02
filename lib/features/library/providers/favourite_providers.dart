import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/track.dart';
import 'library_providers.dart';

/// Favourite flags the user has just set that the database has not yet
/// confirmed, by track key. Applied on top of the stored library by
/// [libraryTracksProvider], so a heart shows in the same frame as the click.
class FavouriteController extends StateNotifier<Map<String, bool>> {
  FavouriteController(this._ref) : super(const {}) {
    // An entry is done once the stored list agrees with it.
    _ref.listen<AsyncValue<List<Track>>>(tracksStreamProvider, (_, next) {
      final tracks = next.valueOrNull;
      if (tracks == null || state.isEmpty) return;
      final stored = {for (final t in tracks) t.trackKey: t.isFavorite};
      final left = {
        for (final e in state.entries)
          if (stored[e.key] != e.value) e.key: e.value,
      };
      if (left.length != state.length) state = left;
    });
  }

  final Ref _ref;

  /// The favourite flag [track] shows now (pending value first).
  bool shown(Track track) => state[track.trackKey] ?? track.isFavorite;

  /// Flips the heart of [track] at once and stores it. If the write fails
  /// the heart goes back to the stored value.
  Future<void> toggle(Track track) async {
    if (track.trackKey.isEmpty) return;
    final key = track.trackKey;
    final next = !shown(track);
    state = {...state, key: next};
    try {
      await _ref.read(libraryRepositoryProvider).setFavorite(track, next);
    } catch (_) {
      if (mounted && state[key] == next) state = {...state}..remove(key);
    }
  }
}

/// Unconfirmed favourite changes (see [FavouriteController]).
final pendingFavouritesProvider =
    StateNotifierProvider<FavouriteController, Map<String, bool>>(
      (ref) => FavouriteController(ref),
    );

/// The library as the user should see it: the stored tracks with any
/// pending heart applied (only changed tracks are copied).
final libraryTracksProvider = Provider<AsyncValue<List<Track>>>((ref) {
  final all = ref.watch(tracksStreamProvider);
  final pending = ref.watch(pendingFavouritesProvider);
  if (pending.isEmpty) return all;
  return all.whenData(
    (tracks) => [
      for (final t in tracks)
        if (pending[t.trackKey] case final fav? when fav != t.isFavorite)
          t.copy(isFavorite: fav)
        else
          t,
    ],
  );
});

/// How many tracks [recentlyPlayedProvider] lists.
const recentlyPlayedLimit = 8;

/// Tracks with a recorded play, newest first (at most [recentlyPlayedLimit]).
final recentlyPlayedProvider = Provider<List<Track>>((ref) {
  final tracks = ref.watch(libraryTracksProvider).valueOrNull ?? const [];
  final played = [
    for (final t in tracks)
      if (t.lastPlayed != null) t,
  ]..sort((a, b) => b.lastPlayed!.compareTo(a.lastPlayed!));
  return played.take(recentlyPlayedLimit).toList();
});
