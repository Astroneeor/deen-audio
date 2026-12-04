import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/ayah_timings.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/providers/download_providers.dart';
import '../../library/providers/library_providers.dart';
import '../../quran/providers/quran_providers.dart';
import '../data/recitation_finder.dart';
import '../data/timings_repository.dart';
import 'recitation_controller.dart';
import 'reciter_providers.dart';

/// Provides the reader of ayah timings saved beside downloads.
final timingsRepositoryProvider = Provider<TimingsRepository>(
  (ref) => TimingsRepository(ref.watch(fileStoreProvider)),
);

/// What can be played for the open surah by the active reciter. Loading
/// until the Library and catalog have loaded (a catalog that fails to load
/// counts as empty); null data when there is no reciter to offer at all.
final surahRecitationProvider = Provider<AsyncValue<SurahRecitation?>>((ref) {
  final tracks = ref.watch(tracksStreamProvider);
  final catalog = ref.watch(catalogProvider);
  if (!tracks.hasValue) {
    return tracks.hasError
        ? AsyncError(tracks.error!, tracks.stackTrace ?? StackTrace.empty)
        : const AsyncLoading();
  }
  if (catalog.isLoading && !catalog.hasValue) return const AsyncLoading();
  final reciter = ref.watch(activeReciterProvider);
  if (reciter == null) return const AsyncData(null);
  return AsyncData(
    findRecitation(
      tracks: tracks.requireValue,
      catalog: catalog.valueOrNull,
      reciter: reciter,
      surah: ref.watch(selectedSurahNumberProvider),
    ),
  );
});

/// The ayah timings of the open surah's recitation, read from where they
/// are cached; null when it has none (not available, scanned audio, or
/// timings missing or unreadable).
final surahTimingsProvider = FutureProvider<AyahTimings?>((ref) async {
  final (path, surah, available) = ref.watch(
    surahRecitationProvider.select((a) {
      final r = a.valueOrNull;
      return (r?.timingsPath, r?.surahNumber, r?.isAvailable ?? false);
    }),
  );
  if (path == null || surah == null || !available) return null;
  return ref.watch(timingsRepositoryProvider).load(path, surah: surah);
});

/// Whether the open surah's recitation is the track loaded in the player
/// (`loaded`), and whether it is playing.
typedef RecitationPlayback = ({bool loaded, bool playing});

/// Provides [RecitationPlayback] for the open surah.
final recitationPlaybackProvider = Provider<RecitationPlayback>((ref) {
  final path = ref.watch(
    surahRecitationProvider.select((a) => a.valueOrNull?.track?.filePath),
  );
  final current = ref.watch(
    queueStateProvider.select((q) => q.valueOrNull?.currentTrack?.filePath),
  );
  final playing = ref.watch(
    playbackStateProvider.select((s) => s.valueOrNull?.playing ?? false),
  );
  final loaded = path != null && path == current;
  return (loaded: loaded, playing: loaded && playing);
});

/// The ayah being recited in the open surah, or null when its recitation is
/// not loaded or has no timings. Changes only when the ayah changes.
final recitingAyahProvider = Provider<int?>((ref) {
  // Watched first and always, so no position is missed while unloaded.
  final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
  if (!ref.watch(recitationPlaybackProvider).loaded) return null;
  return ref.watch(surahTimingsProvider).valueOrNull?.ayahAt(position);
});

/// Keeps the reader on the recitation: when playback moves on to the next
/// surah of the same reciter while the reader shows the surah that was
/// playing, the reader opens the new one. Watched by the Quran screen.
final recitationFollowProvider = Provider<void>((ref) {
  ref.watch(streamTimingsProvider);
  ref.listen(queueStateProvider, (prev, next) {
    final from = prev?.valueOrNull?.currentTrack;
    final to = next.valueOrNull?.currentTrack;
    if (from == null || to == null || from.artist != to.artist) return;
    final a = int.tryParse(from.surahNumber ?? '');
    final b = int.tryParse(to.surahNumber ?? '');
    if (a == null || b == null || a == b) return;
    final selected = ref.read(selectedSurahNumberProvider.notifier);
    if (selected.state == a) selected.state = b;
  });
});
