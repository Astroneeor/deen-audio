import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/models/reading_session.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/core/models/surah.dart';
import 'package:deen_audio/features/reading/data/reading_repository.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:deen_audio/features/reading/data/reading_stats.dart';
import 'package:deen_audio/features/reading/data/visible_ayahs.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  late ReadingRepository repo;
  var clock = DateTime.utc(2026, 12, 1, 9);

  setUp(() {
    db = testDatabase();
    repo = ReadingRepository(
      db,
      SyncStamper(
        session: const LocalAuthSession(deviceId: 'device-1'),
        now: () => clock,
      ),
    );
  });
  tearDown(() => db.close());

  ReadingSession session({int to = 5, int minutes = 2}) => ReadingSession(
    id: 'session-1',
    surahNumber: 18,
    fromAyah: 1,
    toAyah: to,
    startedAt: DateTime.utc(2026, 12, 1, 8),
    endedAt: DateTime.utc(2026, 12, 1, 8, minutes),
  );

  test('saving a session writes one sync-stamped row', () async {
    await repo.saveSession(session());
    final row = (await db.select(db.readingSessions).get()).single;
    expect(row.id, 'session-1');
    expect(row.deviceId, 'device-1');
    expect(row.userId, isNull);
    expect(row.deletedAt, isNull);
    expect(row.updatedAt, clock);
    expect(row.startedAt, DateTime.utc(2026, 12, 1, 8));
    expect(row.endedAt!.isUtc, isTrue);
    expect((row.surahNumber, row.fromAyah, row.toAyah), (18, 1, 5));
  });

  test('saving the same session again updates it in place', () async {
    await repo.saveSession(session());
    clock = clock.add(const Duration(minutes: 1));
    await repo.saveSession(session(to: 9, minutes: 6));
    final rows = await db.select(db.readingSessions).get();
    expect(rows, hasLength(1));
    expect(rows.single.toAyah, 9);
    expect(rows.single.endedAt, DateTime.utc(2026, 12, 1, 8, 6));
    expect(rows.single.updatedAt, clock);
  });

  test(
    'watchSessions emits live sessions and skips soft-deleted ones',
    () async {
      await repo.saveSession(session());
      expect((await repo.watchSessions().first).single, session());

      await (db.update(db.readingSessions)
            ..where((t) => t.id.equals('session-1')))
          .write(ReadingSessionsCompanion(deletedAt: Value(clock)));
      expect(await repo.watchSessions().first, isEmpty);
    },
  );

  test('a row with no end time reads back as zero-length', () async {
    await db
        .into(db.readingSessions)
        .insert(
          ReadingSessionsCompanion.insert(
            id: 'open',
            updatedAt: clock,
            deviceId: 'device-2',
            startedAt: DateTime.utc(2026, 12, 1, 7),
            surahNumber: 1,
            fromAyah: 1,
            toAyah: 7,
          ),
        );
    final s = (await repo.watchSessions().first).single;
    expect(s.duration, Duration.zero);
  });

  test(
    'end to end: reading through the tracker shows up in the stats',
    () async {
      var now = DateTime.utc(2026, 12, 1, 18);
      var n = 0;
      final tracker = ReadingSessionTracker(
        sink: repo,
        now: () => now,
        newId: () => 'e2e-${n++}',
        startTicker: false,
      );
      tracker.show(1, 1, 7);
      now = now.add(const Duration(minutes: 3));
      tracker.hide();
      await tracker.flushed;

      final fatiha = Surah()
        ..number = 1
        ..name = 'ٱلْفَاتِحَة'
        ..englishName = 'Al-Faatiha'
        ..englishNameTranslation = 'The Opening'
        ..numberOfAyahs = 7
        ..revelationType = 'Meccan';
      final stats = computeReadingStats(
        sessions: await repo.watchSessions().first,
        surahs: [fatiha],
        nowUtc: now,
        toLocal: (d) => d,
      );
      expect(stats.readToday, isTrue);
      expect(stats.weekTotal, const Duration(minutes: 3));
      expect(stats.khatm.completed, 1, reason: 'the one-surah Quran is done');
      expect(stats.continueAt!.ayah, 7);
    },
  );

  group('visibleIndexRange', () {
    test('everything fits: the whole surah is on view', () {
      expect(
        visibleIndexRange(
          pixels: 0,
          maxScrollExtent: 0,
          viewport: 600,
          count: 4,
        ),
        (first: 0, last: 3),
      );
    });

    test('top, middle and bottom of a long surah', () {
      // 100 ayahs over 10000 px of content, 1000 px viewport.
      ({int first, int last}) at(double px) => visibleIndexRange(
        pixels: px,
        maxScrollExtent: 9000,
        viewport: 1000,
        count: 100,
      );
      expect(at(0), (first: 0, last: 9));
      expect(at(5000), (first: 50, last: 59));
      expect(at(9000), (first: 90, last: 99));
    });

    test('overscroll is clamped', () {
      final r = visibleIndexRange(
        pixels: -80,
        maxScrollExtent: 900,
        viewport: 100,
        count: 10,
      );
      expect(r.first, 0);
      expect(r.last, greaterThanOrEqualTo(0));
    });
  });
}
