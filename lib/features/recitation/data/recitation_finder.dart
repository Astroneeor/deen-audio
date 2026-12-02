import '../../../core/models/track.dart';
import '../../downloads/data/catalog.dart';
import '../../downloads/data/download_service.dart';
import '../../downloads/data/timings_fetcher.dart';
import '../../library/data/track_order.dart';

/// What the reader can play for one surah by one reciter, from the Library
/// (scanned files and finished downloads) and the download catalog. Nothing
/// here touches the network or the disk.
class SurahRecitation {
  const SurahRecitation({
    required this.reciter,
    required this.surahNumber,
    this.queue = const [],
    this.index = 0,
    this.timingsPath,
    this.catalogFileId,
    this.offersTimings = false,
  });

  final String reciter;
  final int surahNumber;

  /// Every playable surah by [reciter], in surah order, so playback can
  /// carry on into the next surah. Empty when this surah is not available.
  final List<Track> queue;

  /// Position of this surah's track in [queue].
  final int index;

  /// Store path where this surah's ayah timings are (or would be) saved;
  /// null for audio that cannot have timings (scanned files).
  final String? timingsPath;

  /// Catalog file id of a downloaded track, for fetching missing timings.
  final String? catalogFileId;

  /// Whether the catalog offers timings for this recording.
  final bool offersTimings;

  bool get isAvailable => queue.isNotEmpty;

  /// This surah's track, or null when it is not downloaded or scanned.
  Track? get track => isAvailable ? queue[index] : null;
}

/// Reciter names the reader can offer: every catalog reciter pack and every
/// artist of a Quran track in the Library, sorted, without duplicates.
List<String> reciterNames(List<Track> tracks, Catalog? catalog) {
  final names = <String>{
    for (final p in catalog?.packs ?? const <CatalogPack>[])
      if (p.kind == PackKind.quranReciter) p.title,
    for (final t in tracks)
      if (t.type == TrackType.quran && (t.artist ?? '').trim().isNotEmpty)
        t.artist!,
  };
  return names.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

/// Surah numbers [reciter] has a playable track for.
Set<int> availableSurahs(List<Track> tracks, String reciter) => {
  for (final t in tracks)
    if (_isRecitation(t, reciter)) _surahOf(t)!,
};

/// What can be played for [surah] by [reciter]. A downloaded track is
/// preferred over a scanned one for the same surah, since only downloads
/// can carry ayah timings.
SurahRecitation findRecitation({
  required List<Track> tracks,
  required Catalog? catalog,
  required String reciter,
  required int surah,
}) {
  final bySurah = <int, Track>{};
  for (final t in tracks.where((t) => _isRecitation(t, reciter))) {
    final n = _surahOf(t)!;
    final have = bySurah[n];
    if (have == null ||
        (have.source == TrackSourceKind.scanned &&
            t.source == TrackSourceKind.downloaded)) {
      bySurah[n] = t;
    }
  }
  final queue = bySurah.values.toList()..sort(compareTracks);
  final index = queue.indexWhere((t) => _surahOf(t) == surah);
  if (index < 0) {
    return SurahRecitation(reciter: reciter, surahNumber: surah);
  }
  final track = queue[index];
  final fileId =
      track.source == TrackSourceKind.downloaded &&
          track.trackKey.startsWith('dl:')
      ? track.trackKey.substring(3)
      : null;
  final pack = fileId == null ? null : catalog?.packOfFile(fileId);
  final file = fileId == null ? null : catalog?.file(fileId);
  return SurahRecitation(
    reciter: reciter,
    surahNumber: surah,
    queue: List.unmodifiable(queue),
    index: index,
    catalogFileId: file?.id,
    offersTimings: file?.timingsUrl != null,
    timingsPath: pack == null || file == null
        ? null
        : TimingsFetcher.pathFor(DownloadService.pathFor(pack, file)),
  );
}

bool _isRecitation(Track t, String reciter) =>
    t.type == TrackType.quran && t.artist == reciter && _surahOf(t) != null;

int? _surahOf(Track t) => int.tryParse(t.surahNumber?.trim() ?? '');
