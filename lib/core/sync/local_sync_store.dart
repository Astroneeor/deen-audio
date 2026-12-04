import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'sync_table.dart';

/// Where a push stopped: rows are read in (updated_at, id) order and the
/// next push starts after the last row sent.
class PushMark {
  const PushMark(this.updatedAt, this.id);
  final int updatedAt;
  final String id;

  /// Stored as `<ms>:<id>` in device_settings.
  static PushMark? parse(String? s) {
    if (s == null || s.isEmpty) return null;
    final i = s.indexOf(':');
    final ms = int.tryParse(i < 0 ? '' : s.substring(0, i));
    return ms == null ? null : PushMark(ms, s.substring(i + 1));
  }

  @override
  String toString() => '$updatedAt:$id';
}

/// Generic, typed (Drift, no raw SQL) access to any [SyncTable]'s rows as
/// [LocalRow] maps. The sync service is the only user.
class LocalSyncStore {
  LocalSyncStore(this._db);

  final AppDatabase _db;

  Future<T> transaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  GeneratedColumn<int> _updatedAt(SyncTable t) =>
      t.column('updated_at') as GeneratedColumn<int>;
  GeneratedColumn<String> _id(SyncTable t) =>
      t.column('id') as GeneratedColumn<String>;
  GeneratedColumn<String> _str(SyncTable t, String name) =>
      t.column(name) as GeneratedColumn<String>;

  Future<List<LocalRow>> _select(
    SyncTable t,
    Expression<bool>? where, {
    int? limit,
  }) async {
    final q = _db.selectOnly(t.table)..addColumns(t.columns);
    if (where != null) q.where(where);
    q.orderBy([OrderingTerm.asc(_updatedAt(t)), OrderingTerm.asc(_id(t))]);
    if (limit != null) q.limit(limit);
    final rows = await q.get();
    return [
      for (final r in rows) {for (final c in t.columns) c.name: r.read(c)},
    ];
  }

  /// Rows owned by [owner] written after [after] in (updated_at, id) order.
  /// Rows of another account (or of nobody) are never returned: they are
  /// not this account's to upload. With [onlyDevice], only rows last written
  /// by that device (this device's own edits; rows pulled from other devices
  /// are already on the server).
  Future<List<LocalRow>> changedAfter(
    SyncTable t, {
    required String owner,
    PushMark? after,
    String? onlyDevice,
    required int limit,
  }) {
    final u = _updatedAt(t), id = _id(t);
    Expression<bool>? where = _str(t, 'user_id').equals(owner);
    if (after != null) {
      where = where &
          (u.isBiggerThanValue(after.updatedAt) |
              (u.equals(after.updatedAt) & id.isBiggerThanValue(after.id)));
    }
    if (onlyDevice != null) {
      where = where & _str(t, 'device_id').equals(onlyDevice);
    }
    return _select(t, where, limit: limit);
  }

  Future<LocalRow?> byId(SyncTable t, String id) async {
    final rows = await _select(t, _id(t).equals(id));
    return rows.isEmpty ? null : rows.first;
  }

  /// The row sharing [row]'s value for one of the table's natural keys.
  Future<LocalRow?> byNaturalKey(SyncTable t, LocalRow row) async {
    for (final key in t.naturalKeys) {
      if (!key.every(row.containsKey)) continue;
      Expression<bool>? where;
      for (final name in key) {
        final eq = t.column(name).equals(row[name]!);
        where = where == null ? eq : where & eq;
      }
      final rows = await _select(t, where);
      if (rows.isNotEmpty) return rows.first;
    }
    return null;
  }

  /// Inserts [row], or replaces the row with the same id.
  Future<void> put(SyncTable t, LocalRow row) => t.put(_db, row);

  Future<void> deleteById(SyncTable t, String id) =>
      t.deleteWhere(_db, _id(t).equals(id));

  /// Gives [userId] the rows that belong to nobody (made while signed out).
  /// Rows of another account are left alone. Does not touch updated_at:
  /// this is not a user edit.
  Future<void> claimUnowned(SyncTable t, String userId) =>
      t.updateWhere(_db, _str(t, 'user_id').isNull(), {'user_id': userId});

  /// Makes [userId]'s rows belong to nobody (after the account was deleted).
  Future<void> release(SyncTable t, String userId) =>
      t.updateWhere(_db, _str(t, 'user_id').equals(userId), {'user_id': null});

  /// How many rows belong to an account other than [userId].
  Future<int> countOthers(SyncTable t, String userId) async {
    final owner = _str(t, 'user_id');
    final n = _id(t).count();
    final q = _db.selectOnly(t.table)
      ..addColumns([n])
      ..where(owner.isNotNull() & owner.equals(userId).not());
    return (await q.getSingle()).read(n) ?? 0;
  }

  /// Gives the row [oldId] the id [newId] (its content and stamps stay).
  Future<void> rekey(SyncTable t, String oldId, String newId) =>
      t.updateWhere(_db, _id(t).equals(oldId), {'id': newId});

  /// Points [child] rows whose [column] is [oldId] at [newId]. Those owned
  /// by [owner] are stamped as edits by [deviceId] at [at] (UTC ms), so the
  /// new reference is pushed; other accounts' rows only follow locally.
  Future<void> repoint(
    SyncTable child,
    String column,
    String oldId,
    String newId, {
    required String owner,
    required String deviceId,
    required int at,
  }) async {
    final ref = _str(child, column).equals(oldId);
    final mine = _str(child, 'user_id').equals(owner);
    await child.updateWhere(_db, ref & mine,
        {column: newId, 'updated_at': at, 'device_id': deviceId});
    await child.updateWhere(_db, ref, {column: newId});
  }
}
