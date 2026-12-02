import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../downloads/data/timings_fetcher.dart';
import 'recitation_controller.dart';
import 'recitation_providers.dart';

/// Why the reader cannot play, or cannot follow along with, the open surah.
enum RecitationNotice {
  /// No reciter at all: nothing downloaded or scanned, and no catalog.
  noReciter,

  /// The active reciter has not got this surah.
  notDownloaded,

  /// Plays a scanned file, which has no ayah timings.
  scannedOnly,

  /// A download whose timings are missing; they can be fetched.
  timingsMissing,

  /// Those timings are being fetched now.
  fetchingTimings,

  /// The download is an older recording the timings do not fit.
  olderRecording,

  /// Fetching the timings failed; it can be tried again.
  timingsFailed,

  /// The source publishes no timings for this recitation.
  noTimings,
}

/// What the reader should say about the open surah's recitation, or null
/// when it can be played and followed (or is still loading).
final recitationNoticeProvider = Provider<RecitationNotice?>((ref) {
  final recAsync = ref.watch(surahRecitationProvider);
  if (!recAsync.hasValue) return null;
  final rec = recAsync.value;
  if (rec == null) return RecitationNotice.noReciter;
  if (!rec.isAvailable) return RecitationNotice.notDownloaded;
  if (rec.catalogFileId == null) return RecitationNotice.scannedOnly;
  if (!rec.offersTimings) return RecitationNotice.noTimings;
  final timings = ref.watch(surahTimingsProvider);
  if (!timings.hasValue || timings.value != null) return null;
  return switch (ref.watch(timingsFetchProvider(rec.catalogFileId!))) {
    null => RecitationNotice.timingsMissing,
    AsyncLoading() => RecitationNotice.fetchingTimings,
    AsyncData(value: TimingsResult.audioMismatch) =>
      RecitationNotice.olderRecording,
    AsyncData(value: TimingsResult.notOffered) => RecitationNotice.noTimings,
    _ => RecitationNotice.timingsFailed,
  };
});
