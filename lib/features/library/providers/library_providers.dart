import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/foundation_providers.dart';
import '../../../core/models/track.dart';
import '../data/library_repository.dart';
import '../data/library_scanner.dart';
import 'favourite_providers.dart';

// ── Core providers ────────────────────────────────────────────────────────────

/// Repository for all Track CRUD operations.
final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncStamperProvider),
    ref.watch(fileStoreProvider),
  );
});

/// Scanner that picks a folder and populates the repository.
final libraryScannerProvider = Provider<LibraryScanner>((ref) {
  return LibraryScanner(
    ref.watch(libraryRepositoryProvider),
    ref.watch(deviceSettingsRepositoryProvider),
  );
});

// ── Track list providers ──────────────────────────────────────────────────────

/// Live stream of all tracks from the database — updates automatically on DB changes.
final tracksStreamProvider = StreamProvider<List<Track>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchAllTracks();
});

/// Currently selected type filter.  null = show all types.
final trackTypeFilterProvider = StateProvider<TrackType?>((ref) => null);

/// True while the Library shows only favourites (the "Favourites" chip).
final favouritesOnlyProvider = StateProvider<bool>((ref) => false);

/// The Library's list: [libraryTracksProvider] (stored tracks plus pending
/// hearts) narrowed by [favouritesOnlyProvider] and [trackTypeFilterProvider].
/// Returns the same [AsyncValue] shape so widgets can use .when() uniformly.
final filteredTracksProvider = Provider<AsyncValue<List<Track>>>((ref) {
  final all = ref.watch(libraryTracksProvider);
  final filter = ref.watch(trackTypeFilterProvider);
  final favouritesOnly = ref.watch(favouritesOnlyProvider);
  if (filter == null && !favouritesOnly) return all;
  return all.whenData(
    (tracks) => [
      for (final t in tracks)
        if ((filter == null || t.type == filter) &&
            (!favouritesOnly || t.isFavorite))
          t,
    ],
  );
});

// ── Scan state ────────────────────────────────────────────────────────────────

/// Tracks the library folder and the progress / outcome of scans.
///
/// The state's value is the current library folder (null = none chosen yet).
/// It is kept while a scan is running and after a scan fails, so the UI can
/// always show the folder and offer a retry; a failure is exposed through
/// [AsyncValue.error].
class ScanNotifier extends StateNotifier<AsyncValue<String?>> {
  final LibraryScanner _scanner;
  String? _folder;

  /// [windows] is for tests; it defaults to the platform.
  ScanNotifier(this._scanner, {bool? windows})
    : _windows = windows ?? (defaultTargetPlatform == TargetPlatform.windows),
      super(const AsyncData(null)) {
    _restoreLastFolder();
  }

  final bool _windows;

  /// Restore the last-used folder path on startup (for display; tracks come from the database).
  Future<void> _restoreLastFolder() async {
    final last = await _scanner.getLastFolder();
    if (last == null || !mounted || _folder != null) return;
    _folder = last;
    if (state.isLoading) return;
    // A share saved before scans refused them: its tracks are listed but
    // none plays. Say so now, not only after the next rescan.
    state = _windows && isUncPath(last)
        ? AsyncError<String?>(
            const NetworkFolderException(),
            StackTrace.current,
          ).copyWithPrevious(AsyncData(last))
        : AsyncData(last);
  }

  /// Open the OS directory picker, scan, and save.
  /// Cancelling the picker leaves the current folder as it was.
  Future<void> pickAndScan() => _run(_scanner.pickAndScan);

  /// Re-scan the previously used folder (no picker needed).
  Future<void> rescan() {
    final folder = _folder;
    if (folder == null) return pickAndScan();
    return _run(() async {
      await _scanner.scanPath(folder);
      return folder;
    });
  }

  Future<void> _run(Future<String?> Function() scan) async {
    if (state.isLoading) return; // one scan at a time
    state = const AsyncLoading<String?>().copyWithPrevious(AsyncData(_folder));
    try {
      final scanned = await scan();
      if (!mounted) return;
      if (scanned != null) _folder = scanned;
      state = AsyncData(_folder);
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncError<String?>(e, st).copyWithPrevious(AsyncData(_folder));
    }
  }
}

/// Current library folder plus scan progress / failure. See [ScanNotifier].
final scanNotifierProvider =
    StateNotifierProvider<ScanNotifier, AsyncValue<String?>>((ref) {
      return ScanNotifier(ref.watch(libraryScannerProvider));
    });

// ── TrackType display helpers ─────────────────────────────────────────────────

extension TrackTypeX on TrackType {
  String get label => switch (this) {
    TrackType.quran => 'Quran',
    TrackType.adhkar => 'Adhkar',
    TrackType.nasheed => 'Nasheeds',
    TrackType.whiteNoise => 'White Noise',
  };

  IconData get icon => switch (this) {
    TrackType.quran => Icons.menu_book_outlined,
    TrackType.adhkar => Icons.auto_awesome_outlined,
    TrackType.nasheed => Icons.music_note_outlined,
    TrackType.whiteNoise => Icons.waves_outlined,
  };
}
