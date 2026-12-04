import 'dart:async';

import 'package:rxdart/rxdart.dart';

import 'auth_session.dart';
import 'local_sync_store.dart';
import 'sync_cursors.dart';
import 'sync_remote.dart';
import 'sync_service.dart';
import 'sync_steps.dart';
import 'sync_table.dart';

/// Two-way sync of the user-data tables with the self-hosted Supabase
/// server. The network side is a [SyncRemote] (`SupabaseSyncRemote` in the
/// app, a fake in tests). Algorithm: docs/superpowers/specs/
/// 2026-12-01-accounts-and-sync-design.md, "Sync algorithm".
///
/// Repositories never call this; the account controller and the sync
/// scheduler do.
class SupabaseSyncService implements SyncService {
  SupabaseSyncService({
    required LocalSyncStore store,
    required SyncRemote remote,
    required this.tables,
    required this.cursors,
    required this.session,
    DateTime Function()? now,
    int pullPageSize = 500,
    int pushBatchSize = 200,
  })  : _now = now ?? DateTime.now,
        _store = store {
    _steps = SyncSteps(
      store: store,
      remote: remote,
      cursors: cursors,
      session: session,
      now: _now,
      tables: tables,
      pullPageSize: pullPageSize,
      pushBatchSize: pushBatchSize,
    );
  }

  final List<SyncTable> tables;
  final SyncCursors cursors;
  final AuthSession session;
  final LocalSyncStore _store;
  final DateTime Function() _now;
  late final SyncSteps _steps;

  final _status = BehaviorSubject<SyncStatus>.seeded(SyncStatus.idle);
  Future<void>? _running;

  @override
  Stream<SyncStatus> get status => _status.stream;

  SyncStatus get currentStatus => _status.value;

  /// The last failure, for the Account tile; null after a successful sync.
  Object? lastError;

  bool get isSyncing => _running != null;

  /// Links this device's data to [userId] after sign-in. Rows made while
  /// signed out are stamped with the account. Rows that belong to another
  /// account (this device was signed in to it before) are left alone: they
  /// stay on this device, keep their owner and are never uploaded to
  /// [userId]. For a different account than last time the cursors start
  /// over, so everything of this account is pushed and pulled afresh.
  ///
  /// Returns how many rows of other accounts were left alone when the
  /// account changed (0 when signing back in to the same account), so the
  /// caller can tell the user. See docs/sync-readiness.md, "Two accounts on
  /// one device".
  Future<int> attachAccount(String userId) async {
    final previous = await cursors.accountUserId();
    if (previous != userId) {
      await cursors.reset(tables.map((t) => t.name));
      await cursors.setAccountUserId(userId);
    }
    var others = 0;
    for (final t in tables) {
      await _store.claimUnowned(t, userId);
      if (previous != userId) others += await _store.countOthers(t, userId);
    }
    return others;
  }

  /// After the account was deleted: its local rows are kept as local-only
  /// data (user_id cleared) and the cursors are forgotten. Rows of other
  /// accounts keep their owner.
  Future<void> detachAccount() async {
    final userId = session.userId ?? await cursors.accountUserId();
    await cursors.reset(tables.map((t) => t.name));
    await cursors.setAccountUserId(null);
    if (userId == null) return;
    for (final t in tables) {
      await _store.release(t, userId);
    }
  }

  @override
  Future<void> pull() => _run(() async {
        for (final t in tables) {
          await _steps.pull(t);
        }
      });

  @override
  Future<void> push() => _run(_pushAll);

  /// Pull, then push, then record the time. A table never pushed for this
  /// account is pushed first (all its rows: that is how local data is
  /// claimed), so rows pulled from other devices are not sent back. Calls
  /// made while a sync is running join it. Throws the failure (network,
  /// auth, other) after setting [status]; cursors keep what did succeed.
  Future<void> sync() => _run(() async {
        final firstPush = [
          for (final t in tables)
            if (await cursors.pushMark(t.name) == null) t,
        ];
        await _pushAll(firstPush);
        for (final t in tables) {
          await _steps.pull(t);
        }
        await _pushAll();
        await cursors.setLastSyncedAt(_now());
      });

  Future<void> _pushAll([List<SyncTable>? only]) async {
    for (final t in only ?? tables) {
      try {
        await _steps.push(t);
      } on SyncConflictException {
        // Another device made the same natural-key row: pulling merges it
        // into ours (under the server's id), then the push goes through.
        await _steps.pull(t);
        await _steps.push(t);
      }
    }
  }

  Future<void> _run(Future<void> Function() body) {
    if (session.userId == null) return Future.value();
    final running = _running;
    if (running != null) return running;
    final future = _guard(body);
    _running = future;
    return future.whenComplete(() => _running = null);
  }

  Future<void> _guard(Future<void> Function() body) async {
    _status.add(SyncStatus.syncing);
    try {
      await body();
      lastError = null;
      _status.add(SyncStatus.idle);
    } on SyncNetworkException catch (e) {
      lastError = e;
      _status.add(SyncStatus.offline);
      rethrow;
    } on SyncForbiddenException catch (e) {
      lastError = e;
      _status.add(SyncStatus.refused);
      rethrow;
    } catch (e) {
      lastError = e;
      _status.add(SyncStatus.error);
      rethrow;
    }
  }

  Future<void> dispose() => _status.close();
}
