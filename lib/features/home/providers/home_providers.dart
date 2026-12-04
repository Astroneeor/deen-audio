import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/audio/playback_error.dart';
import '../../../core/models/surah.dart';
import '../../../core/models/track.dart';
import '../../adhkar/data/adhkar_repository.dart';
import '../../adhkar/providers/adhkar_providers.dart';
import '../../library/providers/favourite_providers.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../../quran/providers/quran_providers.dart';
import '../../reading/providers/reading_providers.dart';
import '../../quran/providers/quran_search_providers.dart';
import '../../recitation/data/recitation_finder.dart';
import '../../recitation/providers/reciter_providers.dart';
import '../data/home_time.dart';

/// Which adhkar Home offers now (morning until Dhuhr, then evening).
final homeAdhkarTimeProvider = Provider<AdhkarTime>((ref) {
  final now = ref.watch(clockProvider)();
  return adhkarTimeAt(now, ref.watch(prayerScheduleProvider)?.today);
});

/// The last-read position with its surah, for "Continue reading"; null
/// until both have loaded.
final homeLastReadProvider = Provider<({Surah surah, int ayah})?>((ref) {
  final pos = ref.watch(lastReadProvider).valueOrNull;
  final surahs = ref.watch(surahsProvider).valueOrNull;
  if (pos == null || surahs == null) return null;
  for (final s in surahs) {
    if (s.number == pos.surah) return (surah: s, ayah: pos.ayah);
  }
  return null;
});

/// The most recently played track, for "Continue listening".
final homeLastPlayedProvider = Provider<Track?>((ref) {
  final recent = ref.watch(recentlyPlayedProvider);
  return recent.isEmpty ? null : recent.first;
});

/// What Home offers before anything has been played: Al-Faatiha by the
/// preferred reciter, streamed unless it is on this device, with the
/// reciter's following surahs queued behind it. Null while the catalog is
/// loading, or when there is no reciter to offer.
final homeStarterProvider = Provider<SurahRecitation?>((ref) {
  final reciter = ref.watch(preferredReciterProvider);
  if (reciter == null) return null;
  final rec = findRecitation(
    tracks: ref.watch(recitationTracksProvider),
    catalog: ref.watch(recitationCatalogProvider),
    reciter: reciter,
    surah: 1,
  );
  return rec.isAvailable ? rec : null;
});

/// Whether the last thing the player tried was a stream it could not open
/// or keep (offline, most likely), so Home can say so in place.
final homeStreamTroubleProvider = Provider<bool>((ref) {
  final error = ref.watch(playbackErrorProvider).valueOrNull;
  return error != null &&
      (error.kind == PlaybackErrorKind.cannotStream ||
          (error.kind == PlaybackErrorKind.stopped && error.remote));
});

/// What Home's cards do (UI calls these; navigation stays in the UI).
class HomeActions {
  HomeActions(this._ref);

  final Ref _ref;

  /// Plays [track] within its album: the Library tracks of the same type
  /// and artist, in Library order (so a reciter's surahs carry on).
  void continueListening(Track track) {
    final library = _ref.read(libraryTracksProvider).valueOrNull ?? const [];
    final album = [
      for (final t in library)
        if (t.type == track.type && t.artist == track.artist) t,
    ];
    final at = album.indexWhere((t) => t.trackKey == track.trackKey);
    final svc = _ref.read(audioPlayerServiceProvider);
    at < 0 ? svc.playTrack(track) : svc.playQueue(album, startIndex: at);
  }

  /// Plays [homeStarterProvider]: Al-Faatiha, then onward through the
  /// reciter's surahs. Does nothing when there is no starter.
  void listenNow() {
    final rec = _ref.read(homeStarterProvider);
    if (rec == null) return;
    _ref
        .read(audioPlayerServiceProvider)
        .playQueue(rec.queue, startIndex: rec.index);
  }

  /// Makes [reciter] the default reciter (Home's "Change reciter").
  void chooseReciter(String reciter) =>
      _ref.read(defaultReciterProvider.notifier).set(reciter);

  /// Opens the reader at [surah]:[ayah] (ayah at the top).
  void continueReading(int surah, int ayah) {
    _ref.read(quranSearchActionsProvider).revealAyah(surah, ayah);
    _ref.read(quranPaneProvider.notifier).showReader();
  }

  /// Opens Hisn al-Muslim's morning and evening chapter (one chapter holds
  /// both; the card's wording follows the time of day).
  void openAdhkar() => _ref.read(selectedChapterIdProvider.notifier).state =
      HisnBook.morningEveningId;
}

/// Provides [HomeActions].
final homeActionsProvider = Provider<HomeActions>((ref) => HomeActions(ref));
