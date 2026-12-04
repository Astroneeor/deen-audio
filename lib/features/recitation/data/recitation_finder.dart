import '../../../core/audio/track_location.dart';
import '../../../core/models/track.dart';
import '../../downloads/data/catalog.dart';
import '../../downloads/data/download_service.dart';
import '../../downloads/data/timings_fetcher.dart';
import '../../library/data/track_order.dart';

/// What the reader can play for one surah by one reciter: from the Library
/// (scanned files and finished downloads) when it is there, otherwise by
/// streaming the catalog's recording. Nothing here touches the network or
/// the disk; a stream is only opened when the user presses play.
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
  /// From a surah on this device it holds the reciter's surahs on this
  /// device only (it keeps working offline); from a streamed surah it holds
  /// every surah of the reciter, streamed where it is not downloaded.
  final List<Track> queue;

  /// Position of this surah's track in [queue].
  final int index;

  /// Store path where this surah's ayah timings are (or would be) saved;
  /// null for audio that cannot have timings (scanned files).
  final String? timingsPath;

  /// Catalog file id of a downloaded or streamed track, for fetching
  /// missing timings.
  final String? catalogFileId;

  /// Whether the catalog offers timings for this recording.
  final bool offersTimings;

  bool get isAvailable => queue.isNotEmpty;

  /// This surah's track, or null when it is neither on this device nor in
  /// the catalog.
  Track? get track => isAvailable ? queue[index] : null;

  /// Whether this surah plays by streaming (it is not on this device).
  bool get streaming => isRemoteAudio(track?.filePath ?? '');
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

/// The reciter offered when the user has chosen none and has no recitation
/// on this device: the catalog's first reciter pack (the catalog lists its
/// default first).
String? catalogDefaultReciter(Catalog? catalog) => catalog?.packs
    .where((p) => p.kind == PackKind.quranReciter)
    .firstOrNull
    ?.title;

/// Surah numbers [reciter] has a playable track for.
Set<int> availableSurahs(List<Track> tracks, String reciter) => {
  for (final t in tracks)
    if (_isRecitation(t, reciter)) _surahOf(t)!,
};

/// Surah numbers the catalog can stream for [reciter].
Set<int> streamableSurahs(Catalog? catalog, String reciter) => {
  for (final p in _packsOf(catalog, reciter))
    for (final f in p.files)
      if (f.surahNumber != null) f.surahNumber!,
};

/// The track that streams catalog [file] of reciter [pack]. It carries the
/// key the download would have (`dl:<file id>`), so its resume position and
/// play history are the same once it is downloaded.
Track streamTrack(CatalogPack pack, CatalogFile file) => Track()
  ..title = file.title
  ..artist = pack.title
  ..type = TrackType.quran
  ..filePath = file.url.toString()
  ..surahNumber = file.surahNumber?.toString()
  ..trackKey = 'dl:${file.id}'
  ..source = TrackSourceKind.downloaded;

/// What can be played for [surah] by [reciter]. A downloaded track is
/// preferred over a scanned one for the same surah, since only downloads
/// can carry ayah timings; a surah on this device is preferred over
/// streaming it.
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
  if (!bySurah.containsKey(surah)) {
    // Not on this device: stream it, and carry on through the reciter's
    // other surahs the same way.
    final pack = _packsOf(
      catalog,
      reciter,
    ).where((p) => p.files.any((f) => f.surahNumber == surah)).firstOrNull;
    for (final f in pack?.files ?? const <CatalogFile>[]) {
      final n = f.surahNumber;
      if (n != null) bySurah.putIfAbsent(n, () => streamTrack(pack!, f));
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

Iterable<CatalogPack> _packsOf(Catalog? catalog, String reciter) =>
    (catalog?.packs ?? const <CatalogPack>[]).where(
      (p) => p.kind == PackKind.quranReciter && p.title == reciter,
    );

bool _isRecitation(Track t, String reciter) =>
    t.type == TrackType.quran && t.artist == reciter && _surahOf(t) != null;

int? _surahOf(Track t) => int.tryParse(t.surahNumber?.trim() ?? '');
