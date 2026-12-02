import 'dart:async';
import 'dart:math' as math;

import '../../../core/models/reading_session.dart';

/// Where the tracker saves sessions (the reading repository in the app).
abstract class ReadingSessionSink {
  /// Inserts the session, or updates it if a row with its id exists.
  Future<void> saveSession(ReadingSession session);
}

/// Thresholds for [ReadingSessionTracker]. All deliberately conservative.
class ReadingTrackerConfig {
  const ReadingTrackerConfig({
    this.dwell = const Duration(seconds: 3),
    this.maxCredit = const Duration(minutes: 5),
    this.joinGap = const Duration(seconds: 30),
    this.jumpTolerance = 5,
    this.minSession = const Duration(seconds: 20),
    this.tickEvery = const Duration(seconds: 15),
  });

  static const standard = ReadingTrackerConfig();

  /// A screen of ayahs counts as read only once it has stayed on view this
  /// long; screens flicked past while scrolling are not credited.
  final Duration dwell;

  /// The most one unchanged screen can be credited. A reader left open on
  /// the same ayahs is treated as idle after this.
  final Duration maxCredit;

  /// Longest gap (scrolling between dwelt screens) that keeps one session.
  final Duration joinGap;

  /// A dwelt screen more than this many ayahs away from the session's range
  /// starts a new session (the user jumped elsewhere in the surah).
  final int jumpTolerance;

  /// Sessions shorter than this are never saved (browsing, not reading).
  final Duration minSession;

  /// How often progress is saved while the same screen stays on view.
  final Duration tickEvery;
}

class _View {
  _View(this.surah, this.first, this.last, this.since);
  final int surah, first, last;
  final DateTime since;
}

/// Turns "the reader shows ayahs X–Y of surah S" reports into reading
/// sessions. No widgets: the reader reports through [show] / [hide].
///
/// Semantics:
/// - A session is one surah, one contiguous range of ayahs, one unbroken
///   stretch of time with the reader on screen (and the app in front).
/// - A screen is credited only after it has been on view for
///   [ReadingTrackerConfig.dwell], and for at most
///   [ReadingTrackerConfig.maxCredit].
/// - Hiding the reader (other pane, other screen, app in background or
///   closed) ends the session; changing surah or jumping far within the
///   surah starts a new one.
/// - The saved end time is always the last credited moment, so a crash or
///   kill never records time that was not read.
class ReadingSessionTracker {
  ReadingSessionTracker({
    required ReadingSessionSink sink,
    required DateTime Function() now,
    required String Function() newId,
    this.config = ReadingTrackerConfig.standard,
    bool startTicker = true,
  }) : _sink = sink,
       _now = now,
       _newId = newId,
       _startTicker = startTicker;

  final ReadingSessionSink _sink;
  final DateTime Function() _now;
  final String Function() _newId;
  final bool _startTicker;
  final ReadingTrackerConfig config;

  _View? _view;
  ReadingSession? _session;
  ReadingSession? _lastWritten;
  Timer? _ticker;
  Future<void> _writes = Future.value();

  /// Completes once every save requested so far has finished.
  Future<void> get flushed => _writes;

  /// The reader now shows ayahs [first]–[last] of [surah].
  void show(int surah, int first, int last) {
    final v = _view;
    if (v != null && v.surah == surah && v.first == first && v.last == last) {
      return;
    }
    _credit();
    _view = _View(surah, first, last, _now().toUtc());
    if (_startTicker) {
      _ticker ??= Timer.periodic(config.tickEvery, (_) => tick());
    }
  }

  /// The reader is no longer on screen: credit what was read, end the session.
  void hide() {
    _credit();
    _view = null;
    _session = null;
    _ticker?.cancel();
    _ticker = null;
  }

  /// Saves progress on the screen currently on view (called periodically).
  void tick() => _credit();

  void dispose() => hide();

  void _credit() {
    final v = _view;
    if (v == null) return;
    var held = _now().toUtc().difference(v.since);
    if (held < config.dwell) return;
    if (held > config.maxCredit) held = config.maxCredit;
    _commit(v, v.since.add(held));
  }

  bool _continues(ReadingSession s, _View v) =>
      s.surahNumber == v.surah &&
      !v.since.isAfter(s.endedAt.add(config.joinGap)) &&
      v.first <= s.toAyah + config.jumpTolerance &&
      v.last >= s.fromAyah - config.jumpTolerance;

  void _commit(_View v, DateTime end) {
    final s = _session;
    final next = (s == null || !_continues(s, v))
        ? ReadingSession(
            id: _newId(),
            surahNumber: v.surah,
            fromAyah: v.first,
            toAyah: v.last,
            startedAt: v.since,
            endedAt: end,
          )
        : s.copyWith(
            fromAyah: math.min(s.fromAyah, v.first),
            toAyah: math.max(s.toAyah, v.last),
            endedAt: end.isAfter(s.endedAt) ? end : s.endedAt,
          );
    _session = next;
    if (next.duration >= config.minSession && next != _lastWritten) {
      _lastWritten = next;
      _writes = _writes
          .then((_) => _sink.saveSession(next))
          .catchError((Object _) {}); // best effort; the next save retries
    }
  }
}
