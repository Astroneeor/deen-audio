import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/reading_session.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../prayer/providers/prayer_providers.dart' show clockProvider;
import '../../quran/providers/quran_providers.dart';
import '../data/reading_repository.dart';
import '../data/reading_session_tracker.dart';
import '../data/reading_stats.dart';

// The Quran screen's panes (reader, progress, bookmarks) moved beside the
// reader's other state; kept reachable from here.
export '../../quran/providers/quran_pane.dart';

/// Reading history repository (`reading_sessions`, sync-stamped writes).
final readingRepositoryProvider = Provider<ReadingRepository>(
  (ref) => ReadingRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncStamperProvider),
  ),
);

/// The single [ReadingSessionTracker]; the Quran reader reports what is on
/// screen to it. Ends (and saves) any open session when disposed.
final readingTrackerProvider = Provider<ReadingSessionTracker>((ref) {
  final stamper = ref.watch(syncStamperProvider);
  final tracker = ReadingSessionTracker(
    sink: ref.watch(readingRepositoryProvider),
    now: ref.watch(clockProvider),
    newId: stamper.newId,
  );
  ref.onDispose(tracker.dispose);
  return tracker;
});

/// Live reading sessions (not soft-deleted), oldest first.
final readingSessionsProvider = StreamProvider<List<ReadingSession>>(
  (ref) => ref.watch(readingRepositoryProvider).watchSessions(),
);

/// Streak, last 7 days, khatm progress and the continue position, derived
/// from the sessions and the surah list. Kept as a synchronous combination so
/// a new session save updates the numbers without a loading flash.
final readingStatsProvider = Provider<AsyncValue<ReadingStats>>((ref) {
  final sessions = ref.watch(readingSessionsProvider);
  final surahs = ref.watch(surahsProvider);
  if (sessions.hasValue && surahs.hasValue) {
    return AsyncData(
      computeReadingStats(
        sessions: sessions.requireValue,
        surahs: surahs.requireValue,
        nowUtc: ref.watch(clockProvider)().toUtc(),
      ),
    );
  }
  if (sessions.hasError) {
    return AsyncError(sessions.error!, sessions.stackTrace!);
  }
  if (surahs.hasError) return AsyncError(surahs.error!, surahs.stackTrace!);
  return const AsyncLoading();
});
