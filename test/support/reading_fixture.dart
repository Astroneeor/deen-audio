import 'package:deen_audio/core/models/reading_session.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/data/reading_stats.dart';

/// A sink that discards sessions (for screens that mount the tracker).
class NoReadingSink implements ReadingSessionSink {
  @override
  Future<void> saveSession(ReadingSession session) async {}
}

final _kahf = Surah()
  ..number = 18
  ..name = 'ٱلْكَهْف'
  ..englishName = 'Al-Kahf'
  ..englishNameTranslation = 'The Cave'
  ..numberOfAyahs = 110
  ..revelationType = 'Meccan';

List<DayReading> _week(List<int> minutes) => [
  for (var i = 0; i < 7; i++)
    DayReading(DateTime.utc(2026, 11, 7 + i), Duration(minutes: minutes[i])),
];

/// Progress mid-way through a second khatm, with a five-day streak.
ReadingStats readingStatsFixture() => ReadingStats(
  streakDays: 5,
  readToday: true,
  week: _week([12, 0, 18, 25, 9, 31, 14]),
  khatm: const KhatmProgress(
    ayahsCovered: 1204,
    ayahsTotal: 6236,
    surahsComplete: 12,
    surahsTotal: 114,
    completed: 1,
  ),
  continueAt: (surah: _kahf, ayah: 45),
);

/// Before any reading has been recorded.
ReadingStats emptyReadingStats() => ReadingStats(
  streakDays: 0,
  readToday: false,
  week: _week(List.filled(7, 0)),
  khatm: const KhatmProgress(
    ayahsCovered: 0,
    ayahsTotal: 6236,
    surahsComplete: 0,
    surahsTotal: 114,
    completed: 0,
  ),
  continueAt: null,
);
