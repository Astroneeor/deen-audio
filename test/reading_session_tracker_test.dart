import 'package:deen_audio/core/models/reading_session.dart';
import 'package:deen_audio/features/reading/data/reading_session_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sink implements ReadingSessionSink {
  final writes = <ReadingSession>[];

  /// Latest write per session id, in first-write order.
  List<ReadingSession> get sessions {
    final byId = <String, ReadingSession>{};
    for (final w in writes) {
      byId[w.id] = w;
    }
    return byId.values.toList();
  }

  @override
  Future<void> saveSession(ReadingSession session) async => writes.add(session);
}

void main() {
  late DateTime now;
  late _Sink sink;
  late ReadingSessionTracker tracker;
  var ids = 0;

  final t0 = DateTime.utc(2026, 12, 1, 8);
  void at(int seconds) => now = t0.add(Duration(seconds: seconds));

  setUp(() {
    now = t0;
    ids = 0;
    sink = _Sink();
    tracker = ReadingSessionTracker(
      sink: sink,
      now: () => now,
      newId: () => 's${ids++}',
      startTicker: false,
    );
  });

  Future<void> settle() => tracker.flushed;

  test(
    'steady reading of one surah becomes one session with the range read',
    () async {
      tracker.show(18, 1, 4);
      at(40);
      tracker.show(18, 3, 7);
      at(90);
      tracker.show(18, 6, 10);
      at(150);
      tracker.hide();
      await settle();

      final s = sink.sessions.single;
      expect((s.surahNumber, s.fromAyah, s.toAyah), (18, 1, 10));
      expect(s.startedAt, t0);
      expect(s.endedAt, t0.add(const Duration(seconds: 150)));
      expect(s.id, 's0');
    },
  );

  test('timestamps are stored in UTC even when the clock is local', () async {
    now = DateTime(2026, 12, 1, 9);
    tracker.show(1, 1, 7);
    now = now.add(const Duration(minutes: 1));
    tracker.hide();
    await settle();
    final s = sink.sessions.single;
    expect(s.startedAt.isUtc, isTrue);
    expect(s.endedAt.isUtc, isTrue);
  });

  test(
    'fast scrolling through a surah credits only where the reader dwelt',
    () async {
      tracker.show(2, 1, 4);
      at(30);
      // Flick down the surah: each screen is on view for a moment only.
      for (var a = 5, s = 30; a < 200; a += 4, s++) {
        at(s);
        tracker.show(2, a, a + 3);
      }
      at(90);
      tracker.show(2, 200, 203);
      at(140);
      tracker.hide();
      await settle();

      final ranges = [for (final s in sink.sessions) (s.fromAyah, s.toAyah)];
      expect(ranges, [(1, 4), (197, 203)]);
    },
  );

  test('glancing at a surah (under the minimum) records nothing', () async {
    tracker.show(36, 1, 5);
    at(8);
    tracker.hide();
    await settle();
    expect(sink.writes, isEmpty);
  });

  test('changing surah ends the session and starts another', () async {
    tracker.show(1, 1, 7);
    at(60);
    tracker.show(2, 1, 4);
    at(120);
    tracker.hide();
    await settle();

    expect(sink.sessions.map((s) => s.surahNumber), [1, 2]);
    expect(sink.sessions.first.endedAt, t0.add(const Duration(seconds: 60)));
    expect(sink.sessions.last.startedAt, t0.add(const Duration(seconds: 60)));
  });

  test('a screen left open is credited for at most the idle limit', () async {
    tracker.show(67, 1, 6);
    at(3600); // an hour later, still the same screen
    tracker.tick();
    at(3700);
    tracker.show(67, 5, 10); // reading resumes: a new session
    at(3760);
    tracker.hide();
    await settle();

    final s = sink.sessions;
    expect(s, hasLength(2));
    expect(s.first.duration, ReadingTrackerConfig.standard.maxCredit);
    expect(s.last.startedAt, t0.add(const Duration(seconds: 3700)));
    expect(s.last.duration, const Duration(seconds: 60));
  });

  for (final pause in [20, 600]) {
    test('hiding the reader ends the session; hidden time (${pause}s) is '
        'never counted', () async {
      tracker.show(18, 1, 4);
      at(60);
      tracker.hide();
      at(60 + pause);
      tracker.show(18, 1, 4);
      at(60 + pause + 60);
      tracker.hide();
      await settle();

      final total = sink.sessions.fold(
        Duration.zero,
        (Duration sum, s) => sum + s.duration,
      );
      expect(sink.sessions, hasLength(2));
      expect(total, const Duration(minutes: 2));
    });
  }

  test('a brief scroll between screens keeps one session', () async {
    tracker.show(18, 1, 4);
    at(60);
    tracker.show(18, 3, 6); // transient
    at(61);
    tracker.show(18, 5, 8);
    at(120);
    tracker.hide();
    await settle();
    final s = sink.sessions.single;
    expect((s.fromAyah, s.toAyah), (1, 8));
    expect(s.duration, const Duration(minutes: 2));
  });

  test('ticks save progress while reading, so a crash loses little', () async {
    tracker.show(2, 1, 4);
    at(45);
    tracker.tick();
    await settle();
    expect(sink.sessions.single.endedAt, t0.add(const Duration(seconds: 45)));

    at(60);
    tracker.tick();
    await settle();
    expect(sink.sessions.single.endedAt, t0.add(const Duration(seconds: 60)));
    expect(sink.writes, hasLength(2));
  });

  test('repeated ticks with nothing new do not rewrite the row', () async {
    tracker.show(67, 1, 6);
    at(600); // past the idle limit
    tracker.tick();
    at(700);
    tracker.tick();
    at(800);
    tracker.tick();
    await settle();
    expect(sink.writes, hasLength(1));
  });

  test('the same view reported again does not restart the dwell', () async {
    tracker.show(1, 1, 7);
    at(10);
    tracker.show(1, 1, 7);
    at(30);
    tracker.hide();
    await settle();
    expect(sink.sessions.single.duration, const Duration(seconds: 30));
  });

  test('a failing write does not stop later writes', () async {
    var fail = true;
    final flaky = _FlakySink(() => fail);
    final t = ReadingSessionTracker(
      sink: flaky,
      now: () => now,
      newId: () => 'x',
      startTicker: false,
    );
    t.show(1, 1, 7);
    at(30);
    t.tick();
    await t.flushed;
    fail = false;
    at(40);
    t.tick();
    await t.flushed;
    expect(flaky.saved.single.endedAt, t0.add(const Duration(seconds: 40)));
  });
}

class _FlakySink implements ReadingSessionSink {
  _FlakySink(this._fail);
  final bool Function() _fail;
  final saved = <ReadingSession>[];

  @override
  Future<void> saveSession(ReadingSession session) async {
    if (_fail()) throw StateError('disk full');
    saved.add(session);
  }
}
