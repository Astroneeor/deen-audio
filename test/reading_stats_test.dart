import 'package:deen_audio/core/models/reading_session.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/features/reading/data/reading_format.dart';
import 'package:deen_audio/features/reading/data/reading_stats.dart';
import 'package:flutter_test/flutter_test.dart';

// A tiny "Quran" of three surahs (2, 3 and 4 ayahs, 9 in all) keeps the khatm
// arithmetic readable.
List<Surah> _quran() => [
  for (final (n, count) in [(1, 2), (2, 3), (3, 4)])
    Surah()
      ..number = n
      ..name = 'س$n'
      ..englishName = 'S$n'
      ..englishNameTranslation = 'T$n'
      ..numberOfAyahs = count
      ..revelationType = 'Meccan',
];

// The user's zone in these tests: UTC-7, so local midnight is 07:00 UTC.
DateTime _local(DateTime utc) => utc.subtract(const Duration(hours: 7));

var _ids = 0;
ReadingSession _s(
  DateTime startUtc,
  int minutes, {
  int surah = 1,
  int from = 1,
  int to = 1,
}) => ReadingSession(
  id: 'r${_ids++}',
  surahNumber: surah,
  fromAyah: from,
  toAyah: to,
  startedAt: startUtc,
  endedAt: startUtc.add(Duration(minutes: minutes)),
);

ReadingStats _stats(List<ReadingSession> sessions, DateTime nowUtc) =>
    computeReadingStats(
      sessions: sessions,
      surahs: _quran(),
      nowUtc: nowUtc,
      toLocal: _local,
    );

void main() {
  // Now: 2026-12-10 12:00 local (19:00 UTC).
  final now = DateTime.utc(2026, 12, 10, 19);

  test('no sessions: calm zeros, nothing to continue', () {
    final s = _stats([], now);
    expect(s.streakDays, 0);
    expect(s.readToday, isFalse);
    expect(s.weekTotal, Duration.zero);
    expect(s.week.map((d) => d.time), everyElement(Duration.zero));
    expect(s.khatm.ayahsCovered, 0);
    expect(s.khatm.ayahsTotal, 9);
    expect(s.continueAt, isNull);
  });

  test('streak counts consecutive local days ending today', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 8, 15), 5),
      _s(DateTime.utc(2026, 12, 9, 15), 5),
      _s(DateTime.utc(2026, 12, 10, 15), 5),
    ], now);
    expect(s.streakDays, 3);
    expect(s.readToday, isTrue);
  });

  test('not yet read today: the streak through yesterday still stands', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 8, 15), 5),
      _s(DateTime.utc(2026, 12, 9, 15), 5),
    ], now);
    expect(s.streakDays, 2);
    expect(s.readToday, isFalse);
  });

  test('a missed day ends the streak', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 7, 15), 5),
      _s(DateTime.utc(2026, 12, 10, 15), 5),
    ], now);
    expect(s.streakDays, 1);
  });

  test('day boundaries follow local time, not UTC', () {
    // 05:00 UTC on Dec 10 is 22:00 local on Dec 9; 08:00 UTC is Dec 10 local.
    final s = _stats([
      _s(DateTime.utc(2026, 12, 10, 5), 10),
      _s(DateTime.utc(2026, 12, 10, 8), 20),
    ], now);
    expect(s.streakDays, 2, reason: 'two different local days');
    expect(s.week.last.time, const Duration(minutes: 20));
    expect(s.week[5].time, const Duration(minutes: 10));
    expect(s.week.last.day, DateTime.utc(2026, 12, 10));
  });

  test('a session crossing local midnight is split between the two days', () {
    // 06:50–07:10 UTC = 23:50–00:10 local.
    final s = _stats([_s(DateTime.utc(2026, 12, 10, 6, 50), 20)], now);
    expect(s.week[5].time, const Duration(minutes: 10));
    expect(s.week[6].time, const Duration(minutes: 10));
    expect(s.streakDays, 2);
  });

  test('the week is the last 7 local days, oldest first, today last', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 3, 15), 60), // 7 days ago: outside
      _s(DateTime.utc(2026, 12, 4, 15), 15),
      _s(DateTime.utc(2026, 12, 10, 15), 30),
      _s(DateTime.utc(2026, 12, 10, 17), 5),
    ], now);
    expect(s.week, hasLength(7));
    expect(s.week.first.day, DateTime.utc(2026, 12, 4));
    expect(s.week.first.time, const Duration(minutes: 15));
    expect(s.week.last.time, const Duration(minutes: 35));
    expect(s.weekTotal, const Duration(minutes: 50));
  });

  test('khatm progress counts distinct ayahs, overlaps once', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 9, 15), 5, surah: 2, from: 1, to: 2),
      _s(DateTime.utc(2026, 12, 9, 16), 5, surah: 2, from: 2, to: 3),
      _s(DateTime.utc(2026, 12, 10, 15), 5, surah: 3, from: 2, to: 3),
    ], now);
    expect(s.khatm.ayahsCovered, 5);
    expect(s.khatm.surahsComplete, 1);
    expect(s.khatm.surahsTotal, 3);
    expect(s.khatm.fraction, closeAs(5 / 9));
    expect(s.khatm.completed, 0);
  });

  test('covering every ayah completes a khatm and starts the next cycle', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 1, 15), 5, surah: 1, from: 1, to: 2),
      _s(DateTime.utc(2026, 12, 2, 15), 5, surah: 2, from: 1, to: 3),
      _s(DateTime.utc(2026, 12, 3, 15), 5, surah: 3, from: 1, to: 4),
      // Second cycle begins.
      _s(DateTime.utc(2026, 12, 9, 15), 5, surah: 1, from: 1, to: 2),
    ], now);
    expect(s.khatm.completed, 1);
    expect(s.khatm.ayahsCovered, 2);
    expect(s.khatm.surahsComplete, 1);
  });

  test('out-of-range ayahs and unknown surahs are ignored', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 9, 15), 5, surah: 2, from: 0, to: 99),
      _s(DateTime.utc(2026, 12, 9, 16), 5, surah: 77, from: 1, to: 3),
    ], now);
    expect(s.khatm.ayahsCovered, 3);
  });

  test('continue reading points at the end of the latest session', () {
    final s = _stats([
      _s(DateTime.utc(2026, 12, 10, 15), 5, surah: 3, from: 1, to: 3),
      _s(DateTime.utc(2026, 12, 9, 15), 5, surah: 2, from: 1, to: 2),
    ], now);
    expect(s.continueAt!.surah.number, 3);
    expect(s.continueAt!.ayah, 3);
  });
  group('format', () {
    test('reading time', () {
      expect(formatReadingTime(Duration.zero), '0 min');
      expect(formatReadingTime(const Duration(seconds: 40)), 'under 1 min');
      expect(formatReadingTime(const Duration(minutes: 12)), '12 min');
      expect(formatReadingTime(const Duration(hours: 1)), '1 h');
      expect(formatReadingTime(const Duration(minutes: 135)), '2 h 15 min');
    });

    test('counts and percentages', () {
      expect(formatCount(6236), '6,236');
      expect(formatCount(1234567), '1,234,567');
      expect(formatCount(12), '12');
      expect(formatPercent(0), '0%');
      expect(formatPercent(0.004), '0.4%');
      expect(formatPercent(0.1938), '19%');
      expect(formatPercent(0.9999), '99%');
      expect(formatPercent(1), '100%');
    });

    test('weekday labels', () {
      expect(weekdayInitial(DateTime.utc(2026, 12, 1)), 'T'); // Tuesday
      expect(weekdayName(DateTime.utc(2026, 12, 6)), 'Sunday');
    });
  });
}

Matcher closeAs(double v) => closeTo(v, 1e-9);
