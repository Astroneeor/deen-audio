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

  /// Rows written after [after] in (updated_at, id) order. With
  /// [onlyDevice], only rows last written by that device (this device's own
  /// edits; rows pulled from other devices are already on the server).
  Future<List<LocalRow>> changedAfter(
    SyncTable t, {
    PushMark? after,
    String? onlyDevice,
    required int limit,
  }) {
    final u = _updatedAt(t), id = _id(t);
    Expression<bool>? where;
    if (after != null) {
      where = u.isBiggerThanValue(after.updatedAt) |
          (u.equals(after.updatedAt) & id.isBiggerThanValue(after.id));
    }
    if (onlyDevice != null) {
      final mine = _str(t, 'device_id').equals(onlyDevice);
      where = where == null ? mine : where & mine;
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

  /// Sets user_id on every row not already owned by [userId] (null detaches
  /// all rows). Does not touch updated_at: this is not a user edit.
  Future<void> setOwner(SyncTable t, String? userId) {
    final owner = _str(t, 'user_id');
    return t.updateWhere(
      _db,
      userId == null ? null : owner.isNull() | owner.equals(userId).not(),
      {'user_id': userId},
    );
  }
}
