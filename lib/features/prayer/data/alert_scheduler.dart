import 'dart:async';
import 'dart:developer' as developer;

import 'alert_plan.dart';
import 'fired_alert_log.dart';

typedef TimerFactory = Timer Function(Duration wait, void Function() callback);

/// Fires prayer alerts while the app runs (in a window or the tray).
///
/// Rather than one long [Timer] to the next prayer, it re-plans from the wall
/// clock on every tick and never sleeps longer than [maxTick]. Dart timers
/// measure elapsed time, which stops while the computer is suspended and
/// ignores clock changes; the short tick bounds how long either can go
/// unnoticed. Each tick recomputes the plan from the current clock and time
/// zone, so sleep / resume, manual clock changes, DST and time-zone changes
/// are all picked up within [maxTick]. Location and settings changes call
/// [refresh] to re-plan at once.
///
/// Every alert is recorded in the [FiredAlertLog] before it is delivered, so
/// none fires twice, even across restarts.
class AlertScheduler {
  AlertScheduler({
    required DateTime Function() clock,
    required List<PlannedAlert> Function(DateTime now) plan,
    required List<DueAlert> Function(
      List<PlannedAlert> plan,
      DateTime now,
      Set<String> fired,
    )
    select,
    required Future<void> Function(DueAlert alert) deliver,
    required FiredAlertLog log,
    TimerFactory timer = Timer.new,
    this.maxTick = defaultMaxTick,
  }) : _clock = clock,
       _plan = plan,
       _select = select,
       _deliver = deliver,
       _log = log,
       _timerFactory = timer;

  static const defaultMaxTick = Duration(seconds: 30);
  static const _minTick = Duration(milliseconds: 50);

  final Duration maxTick;
  final DateTime Function() _clock;
  final List<PlannedAlert> Function(DateTime now) _plan;
  final List<DueAlert> Function(List<PlannedAlert>, DateTime, Set<String>)
  _select;
  final Future<void> Function(DueAlert alert) _deliver;
  final FiredAlertLog _log;
  final TimerFactory _timerFactory;

  Timer? _timer;
  bool _started = false;
  bool _disposed = false;
  PlannedAlert? _next;

  /// The next alert to fire, as of the last tick.
  PlannedAlert? get nextAlert => _next;

  /// Loads the fired log, then checks immediately and starts ticking.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _log.load();
    if (!_disposed) _tick();
  }

  /// Re-plans now (location, method or alert settings changed).
  void refresh() {
    if (_started && !_disposed) _tick();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }

  void _tick() {
    _timer?.cancel();
    if (_disposed) return;
    final now = _clock();
    List<PlannedAlert> plan;
    try {
      plan = _plan(now);
    } catch (e, st) {
      developer.log(
        'Could not plan alerts',
        name: 'athan',
        error: e,
        stackTrace: st,
      );
      plan = const [];
    }
    for (final due in _select(plan, now, _log.keys)) {
      _log.add(due.alert.key);
      if (due.show) unawaited(_safeDeliver(due));
    }
    _next = nextAlertAfter(plan, now);

    var wait = maxTick;
    final next = _next;
    if (next != null) {
      final untilNext = next.at.difference(now);
      if (untilNext < wait) wait = untilNext;
    }
    if (wait < _minTick) wait = _minTick;
    _timer = _timerFactory(wait, _tick);
  }

  Future<void> _safeDeliver(DueAlert due) async {
    try {
      await _deliver(due);
    } catch (e, st) {
      developer.log(
        'Could not deliver ${due.alert.key}',
        name: 'athan',
        error: e,
        stackTrace: st,
      );
    }
  }
}
