import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../downloads/data/download_service.dart';
import '../../downloads/data/timings_fetcher.dart';
import '../../downloads/providers/download_providers.dart';
import '../data/recitation_finder.dart';
import 'playing_recitation_providers.dart';
import 'recitation_providers.dart';

/// Where a user-requested timings fetch for a catalog file stands: null
/// before any request, loading while it runs, then its result.
final timingsFetchProvider =
    StateProvider.family<AsyncValue<TimingsResult>?, String>((ref, _) => null);

/// What the reader's recitation controls do. Plays through
/// [AudioPlayerService] only, so the player bar and OS media controls show
/// and control the same playback.
class RecitationController {
  RecitationController(this._ref);

  final Ref _ref;

  AudioPlayerService get _audio => _ref.read(audioPlayerServiceProvider);

  /// Plays the open surah (and then the reciter's following surahs), or
  /// pauses / resumes it when it is already the loaded track. A surah that
  /// is not on this device is streamed from the catalog. Does nothing when
  /// it is neither on this device nor in the catalog.
  Future<void> togglePlay() async {
    final rec = _ref.read(surahRecitationProvider).valueOrNull;
    if (rec == null || !rec.isAvailable) return;
    final playback = _ref.read(recitationPlaybackProvider);
    if (playback.playing) return _audio.pause();
    if (playback.loaded) return _audio.resume();
    await _audio.playQueue(rec.queue, startIndex: rec.index);
  }

  /// Seeks to [ayah] when the open surah's recitation is loaded and has
  /// timings; otherwise does nothing.
  Future<void> seekToAyah(int ayah) async {
    if (!_ref.read(recitationPlaybackProvider).loaded) return;
    final start = _ref.read(surahTimingsProvider).valueOrNull?.startOf(ayah);
    if (start != null) await _audio.seek(start);
  }

  /// Fetches the missing ayah timings of the open surah's recitation (or
  /// of [of], the one that is playing): for a download because the user
  /// asked, for a stream because they pressed play (see
  /// [streamTimingsProvider]). They are cached beside where the audio is,
  /// or would be, saved. The outcome lands in [timingsFetchProvider].
  Future<void> fetchMissingTimings({SurahRecitation? of}) async {
    final rec = of ?? _ref.read(surahRecitationProvider).valueOrNull;
    final id = rec?.catalogFileId;
    if (rec == null || id == null) return;
    final status = _ref.read(timingsFetchProvider(id).notifier);
    if (status.state?.isLoading ?? false) return;
    status.state = const AsyncLoading();
    TimingsResult result;
    try {
      result = rec.streaming ? await _fetchStreamed(id) : await _fetch(id);
    } catch (_) {
      result = TimingsResult.failed;
    }
    status.state = AsyncData(result);
    if (result == TimingsResult.saved || result == TimingsResult.present) {
      _ref.invalidate(surahTimingsProvider);
      _ref.invalidate(playingTimingsProvider);
    }
  }

  Future<TimingsResult> _fetch(String id) async {
    final service = await _ref.read(downloadServiceProvider.future);
    final (pack, file) = service.catalog.requireFile(id);
    final fetched = service.timings?.fetch(
      file,
      DownloadService.pathFor(pack, file),
    );
    return await fetched ?? TimingsResult.notOffered;
  }

  /// No download service here: streaming needs neither its queue nor the
  /// database, only the catalog and the fetcher.
  Future<TimingsResult> _fetchStreamed(String id) async {
    final catalog = await _ref.read(catalogProvider.future);
    final (pack, file) = catalog.requireFile(id);
    return _ref
        .read(timingsFetcherProvider)
        .fetch(file, DownloadService.pathFor(pack, file), streamed: true);
  }
}

/// Provides the [RecitationController] the reader's controls call.
final recitationControllerProvider = Provider<RecitationController>(
  (ref) => RecitationController(ref),
);

/// Fetches the ayah timings of a recitation that is being streamed, once
/// it is the loaded track: the user pressed play, and follow-along should
/// work without another button, in the reader and in now playing, whichever
/// surah the reader shows. Tried once per surah; a failure shows in the
/// reader's notice strip with a way to try again. Watched by
/// [recitationFollowProvider] and the notice strip.
final streamTimingsProvider = Provider<void>((ref) {
  void check() {
    final rec = ref.read(playingRecitationProvider);
    final id = rec?.catalogFileId;
    if (rec == null || id == null || !rec.streaming || !rec.offersTimings) {
      return;
    }
    // Still reading the cache, already there, or already asked for.
    final timings = ref.read(playingTimingsProvider);
    if (timings.isLoading || !timings.hasValue || timings.value != null) {
      return;
    }
    if (ref.read(timingsFetchProvider(id)) != null) return;
    ref.read(recitationControllerProvider).fetchMissingTimings(of: rec);
  }

  ref.listen(playingRecitationProvider, (_, __) => check());
  ref.listen(playingTimingsProvider, (_, __) => check());
});
