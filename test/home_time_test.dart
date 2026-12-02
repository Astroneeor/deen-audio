import 'package:deen_audio/features/home/data/home_time.dart';
import 'package:deen_audio/features/prayer/data/prayer_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

DayPrayerTimes _day(DateTime d) => DayPrayerTimes(
  fajr: DateTime(d.year, d.month, d.day, 5, 40),
  sunrise: DateTime(d.year, d.month, d.day, 7, 10),
  dhuhr: DateTime(d.year, d.month, d.day, 12, 41),
  asr: DateTime(d.year, d.month, d.day, 14, 30),
  maghrib: DateTime(d.year, d.month, d.day, 16, 30),
  isha: DateTime(d.year, d.month, d.day, 18, 0),
);

void main() {
  final day = DateTime(2026, 12, 1);

  test('morning adhkar until Dhuhr, evening after', () {
    final t = _day(day);
    expect(adhkarTimeAt(DateTime(2026, 12, 1, 6), t), AdhkarTime.morning);
    expect(adhkarTimeAt(DateTime(2026, 12, 1, 12, 30), t), AdhkarTime.morning);
    expect(adhkarTimeAt(DateTime(2026, 12, 1, 12, 41), t), AdhkarTime.evening);
    expect(adhkarTimeAt(DateTime(2026, 12, 1, 22), t), AdhkarTime.evening);
  });

  test('without prayer times noon is the boundary', () {
    expect(
      adhkarTimeAt(DateTime(2026, 12, 1, 11, 59), null),
      AdhkarTime.morning,
    );
    expect(adhkarTimeAt(DateTime(2026, 12, 1, 12), null), AdhkarTime.evening);
  });

  test('relative times', () {
    final now = DateTime.utc(2026, 12, 1, 12);
    expect(
      formatAgo(now.subtract(const Duration(seconds: 20)), now),
      'just now',
    );
    expect(
      formatAgo(now.subtract(const Duration(minutes: 5)), now),
      '5 min ago',
    );
    expect(formatAgo(now.subtract(const Duration(hours: 3)), now), '3 h ago');
    expect(
      formatAgo(now.subtract(const Duration(hours: 30)), now),
      'yesterday',
    );
    expect(formatAgo(now.subtract(const Duration(days: 4)), now), '4 days ago');
  });

  test('day format', () {
    expect(formatDay(DateTime(2026, 12, 1)), 'Tuesday, 1 December');
  });
}
