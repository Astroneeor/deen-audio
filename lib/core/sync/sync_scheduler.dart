import 'dart:async';
import 'dart:math' as math;

import 'sync_remote.dart';

/// When to sync while signed in: at start, every [interval], when the app
/// comes back to the foreground, and shortly after local writes (a
/// debounced push). After a network failure it retries with backoff
/// (30 s, 1, 2, 4 … up to 15 min); after the server refuses the session it
/// stops until it is started again. After the server refuses the account's
/// changes ([SyncForbiddenException]) it stops trying on its own, since the
/// same answer would come back, until [syncNow] is called by the user.
class SyncScheduler {
  SyncScheduler({
    required Future<void> Function() sync,
    required Future<void> Function() push,
    required Stream<void> localChanges,
    required void Function(Object error) onError,
    this.interval = const Duration(minutes: 10),
    this.debounce = const Duration(seconds: 5),
    this.resumeGap = const Duration(minutes: 2),
    DateTime Function()? now,
  })  : _sync = sync,
        _push = push,
        _localChanges = localChanges,
        _onError = onError,
        _now = now ?? DateTime.now;

  final Future<void> Function() _sync;
  final Future<void> Function() _push;
  final Stream<void> _localChanges;
  final void Function(Object error) _onError;
  final DateTime Function() _now;
  final Duration interval;
  final Duration debounce;

  /// A resume within this long after the last sync does not sync again.
  final Duration resumeGap;

  static const _firstRetry = Duration(seconds: 30);
  static const _maxRetry = Duration(minutes: 15);

  Timer? _next;
  Timer? _debounce;
  StreamSubscription<void>? _changes;
  DateTime? _lastAttempt;
  int _failures = 0;
  bool _running = false;
  bool _busy = false;

  /// The server refused the changes: nothing is tried until [syncNow].
  bool _refused = false;

  bool get isRunning => _running;

  void start() {
    if (_running) return;
    _running = true;
    _changes = _localChanges.listen((_) => _onLocalChange());
    unawaited(syncNow());
  }

  void stop() {
    _running = false;
    _next?.cancel();
    _debounce?.cancel();
    unawaited(_changes?.cancel());
    _changes = null;
  }

  void onResume() {
    if (!_running || _refused) return;
    final last = _lastAttempt;
    if (last != null && _now().difference(last) < resumeGap) return;
    unawaited(syncNow());
  }

  /// Syncs now (joining a sync already running) and plans the next one.
  Future<void> syncNow() {
    _refused = false;
    return _attempt(_sync);
  }

  void _onLocalChange() {
    if (!_running || _busy || _refused) return;
    _debounce?.cancel();
    _debounce = Timer(debounce, () => unawaited(_attempt(_push)));
  }

  Future<void> _attempt(Future<void> Function() step) async {
    if (!_running || _busy) return;
    _busy = true;
    _next?.cancel();
    _lastAttempt = _now();
    try {
      await step();
      _failures = 0;
      _plan(interval);
    } on SyncAuthException catch (e) {
      _onError(e);
      stop();
    } on SyncForbiddenException catch (e) {
      _onError(e);
      _refused = true;
      _debounce?.cancel();
    } catch (e) {
      _onError(e);
      _failures++;
      final backoff = _firstRetry * math.pow(2, _failures - 1).toInt();
      _plan(backoff > _maxRetry ? _maxRetry : backoff);
    } finally {
      _busy = false;
    }
  }

  void _plan(Duration after) {
    if (!_running) return;
    _next?.cancel();
    _next = Timer(after, () => unawaited(syncNow()));
  }
}
