import 'dart:typed_data';

import '../../../core/models/reading_session.dart';
import '../../../core/models/surah.dart';

/// Reading time on one local calendar day ([day] is that date at 00:00,
/// held as a UTC value purely as a calendar key).
class DayReading {
  const DayReading(this.day, this.time);
  final DateTime day;
  final Duration time;
}

/// Progress through the current khatm (a full reading of the Quran). When
/// every ayah has been covered, [completed] goes up and a new cycle begins.
class KhatmProgress {
  const KhatmProgress({
    required this.ayahsCovered,
    required this.ayahsTotal,
    required this.surahsComplete,
    required this.surahsTotal,
    required this.completed,
  });

  final int ayahsCovered;
  final int ayahsTotal;
  final int surahsComplete;
  final int surahsTotal;

  /// Khatms finished before the current cycle.
  final int completed;

  double get fraction => ayahsTotal == 0 ? 0 : ayahsCovered / ayahsTotal;
}

/// Everything the progress view shows, derived from the reading sessions.
class ReadingStats {
  const ReadingStats({
    required this.streakDays,
    required this.readToday,
    required this.week,
    required this.khatm,
    required this.continueAt,
  });

  /// Consecutive local days with reading, ending today, or yesterday when
  /// nothing has been read yet today.
  final int streakDays;
  final bool readToday;

  /// The last 7 local days, oldest first, today last.
  final List<DayReading> week;
  final KhatmProgress khatm;

  /// Where the latest session stopped; null before any reading.
  final ({Surah surah, int ayah})? continueAt;

  Duration get weekTotal => week.fold(Duration.zero, (sum, d) => sum + d.time);
}

DateTime _wall(DateTime l) => DateTime.utc(
  l.year,
  l.month,
  l.day,
  l.hour,
  l.minute,
  l.second,
  l.millisecond,
);

DateTime _dayKey(DateTime l) => DateTime.utc(l.year, l.month, l.day);

/// Derives [ReadingStats]. Timestamps are UTC; day boundaries are the user's
/// local midnight, found through [toLocal] (defaults to the system zone).
/// A session that crosses local midnight is split between the two days.
ReadingStats computeReadingStats({
  required List<ReadingSession> sessions,
  required List<Surah> surahs,
  required DateTime nowUtc,
  DateTime Function(DateTime utc)? toLocal,
}) {
  final local = toLocal ?? (DateTime d) => d.toLocal();

  // ── Time per local day ────────────────────────────────────────────────────
  final perDay = <DateTime, Duration>{};
  for (final s in sessions) {
    var cursor = s.startedAt.toUtc();
    final end = s.endedAt.toUtc();
    while (cursor.isBefore(end)) {
      final wall = _wall(local(cursor));
      final toMidnight = _dayKey(
        wall,
      ).add(const Duration(days: 1)).difference(wall);
      final chunkEnd = cursor.add(toMidnight);
      final stop = chunkEnd.isBefore(end) ? chunkEnd : end;
      final key = _dayKey(wall);
      perDay[key] = (perDay[key] ?? Duration.zero) + stop.difference(cursor);
      cursor = stop;
    }
  }

  final today = _dayKey(local(nowUtc.toUtc()));
  DateTime dayBefore(DateTime d) => DateTime.utc(d.year, d.month, d.day - 1);
  bool readOn(DateTime d) => (perDay[d] ?? Duration.zero) > Duration.zero;

  final readToday = readOn(today);
  var streak = 0;
  for (
    var d = readToday ? today : dayBefore(today);
    readOn(d);
    d = dayBefore(d)
  ) {
    streak++;
  }

  final week = [
    for (var i = 6; i >= 0; i--)
      () {
        final d = DateTime.utc(today.year, today.month, today.day - i);
        return DayReading(d, perDay[d] ?? Duration.zero);
      }(),
  ];

  return ReadingStats(
    streakDays: streak,
    readToday: readToday,
    week: week,
    khatm: _khatm(sessions, surahs),
    continueAt: _continueAt(sessions, surahs),
  );
}

KhatmProgress _khatm(List<ReadingSession> sessions, List<Surah> surahs) {
  // Global index of each surah's first ayah.
  final offset = <int, int>{};
  final count = <int, int>{};
  var total = 0;
  for (final s in surahs) {
    offset[s.number] = total;
    count[s.number] = s.numberOfAyahs;
    total += s.numberOfAyahs;
  }

  var read = Uint8List(total);
  var covered = 0;
  var completed = 0;
  final ordered = [...sessions]
    ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  for (final s in ordered) {
    final base = offset[s.surahNumber];
    final n = count[s.surahNumber];
    if (base == null || n == null) continue;
    final from = s.fromAyah < 1 ? 1 : s.fromAyah;
    final to = s.toAyah > n ? n : s.toAyah;
    for (var a = from; a <= to; a++) {
      if (read[base + a - 1] == 0) {
        read[base + a - 1] = 1;
        covered++;
      }
    }
    if (total > 0 && covered == total) {
      completed++;
      read = Uint8List(total);
      covered = 0;
    }
  }

  var surahsComplete = 0;
  for (final s in surahs) {
    final base = offset[s.number]!;
    var all = s.numberOfAyahs > 0;
    for (var i = 0; i < s.numberOfAyahs && all; i++) {
      all = read[base + i] == 1;
    }
    if (all) surahsComplete++;
  }

  return KhatmProgress(
    ayahsCovered: covered,
    ayahsTotal: total,
    surahsComplete: surahsComplete,
    surahsTotal: surahs.length,
    completed: completed,
  );
}

({Surah surah, int ayah})? _continueAt(
  List<ReadingSession> sessions,
  List<Surah> surahs,
) {
  ReadingSession? latest;
  for (final s in sessions) {
    if (latest == null || s.endedAt.isAfter(latest.endedAt)) latest = s;
  }
  if (latest == null) return null;
  for (final surah in surahs) {
    if (surah.number == latest.surahNumber) {
      final ayah = latest.toAyah.clamp(1, surah.numberOfAyahs);
      return (surah: surah, ayah: ayah);
    }
  }
  return null;
}
