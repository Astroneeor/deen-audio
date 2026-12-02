import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:rxdart/rxdart.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/track.dart';
import '../../../core/storage/file_store.dart';
import '../../../core/sync/sync_stamper.dart';
import 'track_order.dart';
import 'track_state_writer.dart';

/// Reads and writes the audio library in the SQLite [AppDatabase].
///
/// Tracks are device-local (`tracks`); favourite and last-played are user
/// data (`track_states`, keyed by track key) so they survive rescans and can
/// sync. Both are joined into [Track] on read.
class LibraryRepository {
  LibraryRepository(this._db, SyncStamper stamper, this._files)
      : _states = TrackStateWriter(_db, stamper);

  final AppDatabase _db;
  final FileStore _files;
  final TrackStateWriter _states;

  // ── Reads ─────────────────────────────────────────────────────────────────

  /// All tracks, in [compareTracks] order.
  Future<List<Track>> getAllTracks() => watchAllTracks().first;

  /// Live list: emits now and after every change to tracks or their state.
  ///
  /// Tracks and states are watched separately: a heart or a play only
  /// re-reads the (small) state table and re-applies it to the already
  /// sorted tracks, synchronously.
  Stream<List<Track>> watchAllTracks() async* {
    final base = await _files.basePath();
    final sorted = _db
        .select(_db.tracks)
        .watch()
        .map((rows) => [for (final r in rows) _toTrack(r, base)]..sort(compareTracks));
    yield* Rx.combineLatest2(sorted, _states.watch(), _applyStates);
  }

  /// Live, non-deleted per-track state rows by track key.
  Stream<Map<String, TrackStateRow>> watchStates() => _states.watch();

  Future<int> count() async {
    final n = countAll();
    return (await (_db.selectOnly(_db.tracks)..addColumns([n])).getSingle())
        .read(n)!;
  }

  Track _toTrack(TrackRow t, String base) {
    final downloaded = t.source == TrackSourceKind.downloaded.name;
    return Track()
      ..id = t.id
      ..title = t.title
      ..artist = t.artist
      ..type = TrackType.values.byName(t.type)
      ..filePath = downloaded
          ? p.joinAll([base, ...normaliseStorePath(t.filePath).split('/')])
          : t.filePath
      ..duration = t.durationMs
      ..surahNumber = t.surahNumber
      ..trackKey = t.trackKey
      ..source = TrackSourceKind.values.byName(t.source);
  }

  static List<Track> _applyStates(
    List<Track> tracks,
    Map<String, TrackStateRow> states,
  ) => [
    for (final t in tracks)
      if (states[t.trackKey] case final s?)
        (t.copy(isFavorite: s.isFavorite)..lastPlayed = s.lastPlayed)
      else
        t,
  ];

  // ── Scanned tracks ────────────────────────────────────────────────────────

  /// `lib:<path relative to the library folder>`, always with `/`.
  static String libraryKey(String filePath, String libraryRoot) =>
      'lib:${p.posix.joinAll(p.split(p.relative(filePath, from: libraryRoot)))}';

  /// Makes the scanned part of the library match a fresh scan, in one
  /// transaction. Downloaded tracks and all `track_states` are untouched.
  ///
  /// A file that was already known (same key) keeps its id and measured
  /// duration while title / artist / type are refreshed. Files no longer on
  /// disk are removed, except those under one of the [keepUnder] directories:
  /// folders the scanner could not read, whose contents are unknown.
  Future<void> replaceAllTracks(
    List<Track> scanned, {
    required String libraryRoot,
    Iterable<String> keepUnder = const [],
  }) =>
      _db.transaction(() async {
        final old = {
          for (final r in await (_db.select(_db.tracks)
                ..where((t) => t.source.equals(TrackSourceKind.scanned.name)))
              .get())
            r.trackKey: r,
        };
        final fresh = {
          for (final t in scanned) libraryKey(t.filePath, libraryRoot): t,
        };

        final inserts = <TracksCompanion>[];
        final updates = <(int, TracksCompanion)>[];
        for (final e in fresh.entries) {
          final t = e.value;
          final prev = old.remove(e.key);
          if (prev == null) {
            inserts.add(TracksCompanion.insert(
              title: t.title,
              artist: Value(t.artist),
              type: t.type.name,
              filePath: t.filePath,
              durationMs: Value(t.duration),
              surahNumber: Value(t.surahNumber),
              trackKey: e.key,
              source: TrackSourceKind.scanned.name,
            ));
            continue;
          }
          final duration = t.duration == 0 ? prev.durationMs : t.duration;
          final surah = t.surahNumber ?? prev.surahNumber;
          // A rescan mostly finds files unchanged: write only real changes.
          if (prev.title == t.title &&
              prev.artist == t.artist &&
              prev.type == t.type.name &&
              prev.filePath == t.filePath &&
              prev.durationMs == duration &&
              prev.surahNumber == surah) {
            continue;
          }
          updates.add((
            prev.id,
            TracksCompanion(
              title: Value(t.title),
              artist: Value(t.artist),
              type: Value(t.type.name),
              filePath: Value(t.filePath),
              durationMs: Value(duration),
              surahNumber: Value(surah),
            ),
          ));
        }
        // One prepared batch instead of an awaited statement per file.
        await _db.batch((b) {
          b.insertAll(_db.tracks, inserts);
          for (final (id, row) in updates) {
            b.update(_db.tracks, row, where: (t) => t.id.equals(id));
          }
        });

        // What is left in `old` was not seen by this scan.
        final gone = [
          for (final r in old.values)
            if (!keepUnder.any((dir) => p.isWithin(dir, r.filePath))) r.id,
        ];
        await (_db.delete(_db.tracks)..where((r) => r.id.isIn(gone))).go();
      });

  // ── Downloaded tracks ─────────────────────────────────────────────────────

  /// Adds (or refreshes) the track for a completed download.
  Future<void> upsertDownloadedTrack({
    required String catalogFileId,
    required String title,
    required String artist,
    required TrackType type,
    required String relativePath,
    String? surahNumber,
  }) =>
      _db.into(_db.tracks).insert(
            TracksCompanion.insert(
              title: title,
              artist: Value(artist),
              type: type.name,
              filePath: relativePath,
              surahNumber: Value(surahNumber),
              trackKey: 'dl:$catalogFileId',
              source: TrackSourceKind.downloaded.name,
            ),
            onConflict: DoUpdate(
              (_) => TracksCompanion(
                title: Value(title),
                artist: Value(artist),
                type: Value(type.name),
                filePath: Value(relativePath),
                surahNumber: Value(surahNumber),
              ),
              target: [_db.tracks.trackKey],
            ),
          );

  /// Which of [catalogFileIds] already have a downloaded track.
  Future<Set<String>> downloadedFileIds(Iterable<String> catalogFileIds) async {
    final keys = [for (final id in catalogFileIds) 'dl:$id'];
    final q = _db.select(_db.tracks)..where((t) => t.trackKey.isIn(keys));
    return {for (final r in await q.get()) r.trackKey.substring(3)};
  }

  /// Removes the track of a deleted download. Its favourite/last-played state
  /// is kept, so a re-download restores it.
  Future<void> removeDownloadedTrack(String catalogFileId) => (_db
          .delete(_db.tracks)
        ..where((t) => t.trackKey.equals('dl:$catalogFileId')))
      .go();

  // ── User state ────────────────────────────────────────────────────────────

  /// Records a measured duration (ms) for [track].
  Future<void> updateDuration(Track track, int milliseconds) =>
      (_db.update(_db.tracks)..where((t) => t.id.equals(track.id)))
          .write(TracksCompanion(durationMs: Value(milliseconds)));

  /// Flips the stored favourite flag of [track] (in `track_states`).
  ///
  /// The current value is read inside the write transaction, so a stale
  /// [track] cannot cause a wrong write. Throws [ArgumentError] if [track]
  /// was never stored (empty trackKey).
  Future<void> toggleFavorite(Track track) async {
    _requireKey(track);
    track.isFavorite = await _states.toggleFavorite(track.trackKey);
  }

  /// Stores [favourite] for [track] (used by the optimistic heart).
  Future<void> setFavorite(Track track, bool favourite) {
    _requireKey(track);
    return _states.setFavorite(track.trackKey, favourite);
  }

  /// Records that [track] was just played. Throws [ArgumentError] if [track]
  /// was never stored (empty trackKey).
  Future<void> markPlayed(Track track) async {
    _requireKey(track);
    track.lastPlayed = await _states.markPlayed(track.trackKey);
  }

  void _requireKey(Track track) => track.trackKey.isEmpty
      ? throw ArgumentError.value(track.title, 'track', 'has no trackKey')
      : null;
}
