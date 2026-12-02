import 'auth_session.dart';
import 'local_sync_store.dart';
import 'sync_cursors.dart';
import 'sync_remote.dart';
import 'sync_table.dart';

/// Pull and push for one table. Cursors move only after a page or batch has
/// been fully applied, so an interrupted sync resumes without losing data.
class SyncSteps {
  SyncSteps({
    required this.store,
    required this.remote,
    required this.cursors,
    required this.session,
    required this.now,
    this.pullPageSize = 500,
    this.pushBatchSize = 200,
    this.pullOverlap = const Duration(minutes: 1),
  });

  final LocalSyncStore store;
  final SyncRemote remote;
  final SyncCursors cursors;
  final AuthSession session;
  final DateTime Function() now;
  final int pullPageSize;
  final int pushBatchSize;

  /// Each pull re-reads this much before the cursor: a transaction that
  /// started earlier but committed later can carry an older
  /// server_updated_at. Re-applied rows are no-ops (same write).
  final Duration pullOverlap;

  // ── Pull ──────────────────────────────────────────────────────────────────

  Future<void> pull(SyncTable t) async {
    final cursor = await cursors.pullCursor(t.name);
    DateTime? since = cursor?.subtract(pullOverlap);
    String? afterId;
    while (true) {
      final page = await remote.changedSince(t.name,
          since: since, afterId: afterId, limit: pullPageSize);
      if (page.isEmpty) return;
      var newest = cursor;
      await store.transaction(() async {
        for (final row in page) {
          await applyRemote(t, row);
        }
      });
      for (final row in page) {
        final at = DateTime.parse(row['server_updated_at']! as String).toUtc();
        if (newest == null || at.isAfter(newest)) newest = at;
      }
      await cursors.setPullCursor(t.name, newest!);
      if (page.length < pullPageSize) return;
      since = DateTime.parse(page.last['server_updated_at']! as String);
      afterId = page.last['id']! as String;
    }
  }

  /// Merges one server row into SQLite: last write wins. A local row with
  /// the same natural key but another id (the same bookmark made on two
  /// devices) takes the server's id, so both devices converge on one row.
  Future<void> applyRemote(SyncTable t, SyncRow remoteRow) async {
    final incoming = t.toLocal(remoteRow);
    if (t.isLocalOnly(incoming)) return;
    final id = incoming['id']! as String;
    final existing =
        await store.byId(t, id) ?? await store.byNaturalKey(t, incoming);
    if (existing == null) return store.put(t, incoming);

    final sameId = existing['id'] == id;
    if (isNewerWrite(incoming, existing)) {
      if (!sameId) await store.deleteById(t, existing['id']! as String);
      return store.put(t, incoming);
    }
    if (!sameId) {
      // Local content wins, under the server's id; push it again.
      await store.deleteById(t, existing['id']! as String);
      await store.put(t, {...existing, 'id': id});
      await _pushAgainFrom(t, existing['updated_at']! as int);
    }
  }

  Future<void> _pushAgainFrom(SyncTable t, int updatedAt) async {
    final mark = await cursors.pushMark(t.name);
    if (mark != null && mark.updatedAt >= updatedAt) {
      await cursors.setPushMark(t.name, PushMark(updatedAt - 1, ''));
    }
  }

  // ── Push ──────────────────────────────────────────────────────────────────

  /// Sends this device's edits since the last push. Before the first push
  /// for an account the mark is empty and every local row is sent (that is
  /// how rows made before sign-in are claimed). If the clock has gone back
  /// behind the mark, everything is sent again; the server ignores rows it
  /// already has.
  Future<void> push(SyncTable t) async {
    final userId = session.userId;
    if (userId == null) return;
    var mark = await cursors.pushMark(t.name);
    if (mark != null && now().toUtc().millisecondsSinceEpoch < mark.updatedAt) {
      mark = null;
    }
    final everything = mark == null;
    while (true) {
      final batch = await store.changedAfter(t,
          after: mark,
          onlyDevice: everything ? null : session.deviceId,
          limit: pushBatchSize);
      if (batch.isEmpty) {
        // From now on only this device's edits are sent.
        if (everything) await cursors.setPushMark(t.name, const PushMark(0, ''));
        return;
      }
      final outgoing = [
        for (final row in batch)
          if (!t.isLocalOnly(row)) {...t.toRemote(row), 'user_id': userId},
      ];
      if (outgoing.isNotEmpty) {
        final stored = await remote.upsert(t.name, outgoing);
        await store.transaction(() => _applyStored(t, batch, stored));
      }
      final last = batch.last;
      mark = PushMark(last['updated_at']! as int, last['id']! as String);
      await cursors.setPushMark(t.name, mark);
      if (batch.length < pushBatchSize) return;
    }
  }

  /// Takes the server's copy of each pushed row (the winner, or our row with
  /// a clamped time) unless the row was edited again while pushing.
  Future<void> _applyStored(
    SyncTable t,
    List<LocalRow> sent,
    List<SyncRow> stored,
  ) async {
    final sentById = {for (final r in sent) r['id']: r};
    for (final s in stored) {
      final row = t.toLocal(s);
      final before = sentById[row['id']];
      final current = await store.byId(t, row['id']! as String);
      if (before == null || current == null) continue;
      final unchanged = current['updated_at'] == before['updated_at'] &&
          current['device_id'] == before['device_id'];
      if (unchanged) await store.put(t, row);
    }
  }
}
