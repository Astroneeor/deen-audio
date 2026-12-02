import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_player_service.dart';
import '../../downloads/data/download_service.dart';
import '../../downloads/data/timings_fetcher.dart';
import '../../downloads/providers/download_providers.dart';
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
  /// pauses / resumes it when it is already the loaded track. Does nothing
  /// when the surah is not downloaded or scanned.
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

  /// Fetches the missing ayah timings of the open surah's download (the
  /// user asked for it). The outcome lands in [timingsFetchProvider].
  Future<void> fetchMissingTimings() async {
    final id = _ref.read(surahRecitationProvider).valueOrNull?.catalogFileId;
    if (id == null) return;
    final status = _ref.read(timingsFetchProvider(id).notifier);
    if (status.state?.isLoading ?? false) return;
    status.state = const AsyncLoading();
    TimingsResult result;
    try {
      final service = await _ref.read(downloadServiceProvider.future);
      final (pack, file) = service.catalog.requireFile(id);
      result =
          await service.timings?.fetch(
            file,
            DownloadService.pathFor(pack, file),
          ) ??
          TimingsResult.notOffered;
    } catch (_) {
      result = TimingsResult.failed;
    }
    status.state = AsyncData(result);
    if (result == TimingsResult.saved || result == TimingsResult.present) {
      _ref.invalidate(surahTimingsProvider);
    }
  }
}

/// Provides the [RecitationController] the reader's controls call.
final recitationControllerProvider = Provider<RecitationController>(
  (ref) => RecitationController(ref),
);
