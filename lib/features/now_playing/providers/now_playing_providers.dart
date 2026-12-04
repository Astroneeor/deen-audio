import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/ayah.dart';
import '../../../core/models/surah.dart';
import '../../../core/models/track.dart';
import '../../quran/providers/quran_providers.dart';
import '../../recitation/providers/playing_recitation_providers.dart';
import '../../recitation/providers/recitation_providers.dart';

/// The ayah being recited and its neighbours, for follow-along.
@immutable
class FollowAlong {
  const FollowAlong({
    required this.current,
    required this.total,
    this.previous,
    this.next,
  });

  final Ayah current;
  final Ayah? previous;
  final Ayah? next;

  /// Ayahs in the surah.
  final int total;
}

/// What the now-playing view shows for the current track.
@immutable
class NowPlaying {
  const NowPlaying({
    required this.title,
    this.artist,
    this.type,
    this.surah,
    this.follow,
  });

  final String title;

  /// Reciter for Quran, artist otherwise.
  final String? artist;

  /// Null when the track is not in the queue (e.g. restored metadata only).
  final TrackType? type;

  /// The surah of a Quran track, when known.
  final Surah? surah;

  /// Set while a surah is recited with timings.
  final FollowAlong? follow;
}

/// Whether the now-playing view is open over the content area. Opened from
/// the player bar's track info; closed with Esc, its close button,
/// navigation, or choosing a tab or search result.
final nowPlayingOpenProvider = StateProvider<bool>((ref) => false);

/// The current track as the now-playing view shows it, or null when nothing
/// is loaded. Follow-along comes from the track that is playing (its reciter
/// and surah, see [playingAyahProvider]), whatever surah the reader shows:
/// it is set while that recitation has ayah timings.
final nowPlayingProvider = Provider<NowPlaying?>((ref) {
  // Now playing can be open when the Quran screen never was ("Listen now"
  // on Home): the timings of a stream are fetched, and the reader's surah
  // keeps up with the queue, from here as well.
  ref.watch(recitationFollowProvider);
  final media = ref.watch(currentTrackProvider).valueOrNull;
  final track = ref.watch(
    queueStateProvider.select((q) => q.valueOrNull?.currentTrack),
  );
  if (media == null && track == null) return null;

  final number = track?.type == TrackType.quran
      ? int.tryParse(track?.surahNumber ?? '')
      : null;
  final surah = number == null
      ? null
      : ref
            .watch(surahsProvider)
            .valueOrNull
            ?.where((s) => s.number == number)
            .firstOrNull;

  FollowAlong? follow;
  final reciting = surah == null ? null : ref.watch(playingAyahProvider);
  if (reciting != null) {
    final ayahs = ref.watch(playingAyahsProvider).valueOrNull ?? const [];
    final i = ayahs.indexWhere(
      (a) => a.surahNumber == number && a.ayahNumber == reciting,
    );
    if (i >= 0) {
      follow = FollowAlong(
        current: ayahs[i],
        previous: i > 0 ? ayahs[i - 1] : null,
        next: i + 1 < ayahs.length ? ayahs[i + 1] : null,
        total: surah!.numberOfAyahs,
      );
    }
  }

  return NowPlaying(
    title: media?.title ?? track!.title,
    artist: media?.artist ?? track?.artist,
    type: track?.type,
    surah: surah,
    follow: follow,
  );
});
