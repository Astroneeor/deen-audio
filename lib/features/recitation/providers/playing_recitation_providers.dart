import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../../core/models/ayah.dart';
import '../../../core/models/ayah_timings.dart';
import '../../../core/models/track.dart';
import '../../quran/providers/quran_providers.dart';
import '../data/recitation_finder.dart';
import 'recitation_providers.dart';
import 'reciter_providers.dart';

// The recitation that is loaded in the player, whatever the Quran reader
// shows: now playing follows along from these. (The reader's own providers,
// in recitation_providers.dart, are about the surah that is open in it.)

/// The loaded track as a recitation (its reciter and surah, where its ayah
/// timings are kept, whether it streams), or null when the loaded track is
/// not a surah the Library or the catalog knows by that reciter. A scanned
/// file is not matched to a download of the same surah: the timings belong
/// to one recording.
final playingRecitationProvider = Provider<SurahRecitation?>((ref) {
  final track = ref.watch(
    queueStateProvider.select((q) => q.valueOrNull?.currentTrack),
  );
  if (track == null || track.type != TrackType.quran) return null;
  final surah = int.tryParse(track.surahNumber?.trim() ?? '');
  final reciter = track.artist;
  if (surah == null || reciter == null) return null;
  final rec = findRecitation(
    tracks: ref.watch(recitationTracksProvider),
    catalog: ref.watch(recitationCatalogProvider),
    reciter: reciter,
    surah: surah,
  );
  return rec.track?.filePath == track.filePath ? rec : null;
});

/// The ayah timings of the loaded recitation, read from where they are
/// cached; null when it has none.
final playingTimingsProvider = FutureProvider<AyahTimings?>((ref) async {
  final (path, surah) = ref.watch(
    playingRecitationProvider.select((r) => (r?.timingsPath, r?.surahNumber)),
  );
  if (path == null || surah == null) return null;
  return ref.watch(timingsRepositoryProvider).load(path, surah: surah);
});

/// The ayah being recited in the loaded track, or null when it is not a
/// recitation with timings. Changes only when the ayah changes.
final playingAyahProvider = Provider<int?>((ref) {
  // Watched first and always, so no position is missed.
  final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
  final surah = ref.watch(
    playingRecitationProvider.select((r) => r?.surahNumber),
  );
  if (surah == null) return null;
  final timings = ref.watch(playingTimingsProvider).valueOrNull;
  // While the next surah's timings load, the last surah's are still here.
  if (timings == null || timings.surahNumber != surah) return null;
  return timings.ayahAt(position);
});

/// The ayahs of the surah being recited (empty when none is).
final playingAyahsProvider = FutureProvider<List<Ayah>>((ref) async {
  final surah = ref.watch(
    playingRecitationProvider.select((r) => r?.surahNumber),
  );
  if (surah == null) return const [];
  await ref.watch(quranInitProvider.future);
  return ref.watch(quranRepositoryProvider).getAyahs(surah);
});
