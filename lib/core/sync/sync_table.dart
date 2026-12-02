import 'package:drift/drift.dart';

import 'sync_remote.dart';

/// Local SQL values of one row, keyed by column name (timestamps as UTC
/// milliseconds, booleans as bool), as read from and written to SQLite.
typedef LocalRow = Map<String, Object?>;

/// One synced table. Everything sync needs is read from the Drift table
/// itself (columns, which ones are timestamps, natural keys), so wiring up a
/// new sync-ready table is one line in `syncTables`.
///
/// The server table has the same name and the same column names, plus
/// `server_updated_at`.
class SyncTable<T extends Table, D> {
  SyncTable(this.table, {this.localOnly});

  /// The Drift table; it must use `SyncColumns`.
  final TableInfo<T, D> table;

  /// Rows this returns true for stay on this device: they are never pushed,
  /// and ignored if they arrive from the server.
  final bool Function(LocalRow row)? localOnly;

  String get name => table.actualTableName;

  List<GeneratedColumn> get columns => table.$columns;

  GeneratedColumn column(String name) => table.columnsByName[name]!;

  /// The table's natural keys (its unique keys), as column-name lists.
  List<List<String>> get naturalKeys => [
        for (final key in table.uniqueKeys) [for (final c in key) c.name],
      ];

  bool isLocalOnly(LocalRow row) => localOnly?.call(row) ?? false;

  static bool _isTimestamp(GeneratedColumn c) =>
      c is GeneratedColumnWithTypeConverter<DateTime?, int>;

  /// Local row → server JSON. Timestamps become ISO-8601 UTC text.
  SyncRow toRemote(LocalRow row) => {
        for (final c in columns)
          if (row.containsKey(c.name))
            c.name: _isTimestamp(c) && row[c.name] != null
                ? msToIso(row[c.name]! as int)
                : row[c.name],
      };

  /// Server JSON → local row. Unknown server columns (such as
  /// `server_updated_at`) are dropped; timestamps become UTC milliseconds.
  LocalRow toLocal(SyncRow row) {
    final out = <String, Object?>{};
    for (final c in columns) {
      if (!row.containsKey(c.name)) continue;
      final v = row[c.name];
      if (v == null) {
        out[c.name] = null;
      } else if (_isTimestamp(c)) {
        out[c.name] = isoToMs(v as String);
      } else if (c.type == DriftSqlType.bool) {
        out[c.name] = v == true || v == 1;
      } else if (c.type == DriftSqlType.int) {
        out[c.name] = (v as num).toInt();
      } else {
        out[c.name] = v;
      }
    }
    return out;
  }

  /// [row] as a Drift insertable for this table (typed by the table's row
  /// class, which is why this lives here and not in the store).
  Insertable<D> insertable(LocalRow row) => RawValuesInsertable<D>({
        for (final e in row.entries) e.key: Variable<Object>(e.value),
      });

  Future<void> put(DatabaseConnectionUser db, LocalRow row) =>
      db.into(table).insertOnConflictUpdate(insertable(row));

  Future<int> deleteWhere(DatabaseConnectionUser db, Expression<bool> where) =>
      (db.delete(table)..where((_) => where)).go();

  Future<int> updateWhere(
    DatabaseConnectionUser db,
    Expression<bool>? where,
    LocalRow values,
  ) {
    final q = db.update(table);
    if (where != null) q.where((_) => where);
    return q.write(insertable(values));
  }

  static String msToIso(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

  /// Parses server time text (µs precision, any offset) to UTC milliseconds.
  static int isoToMs(String iso) =>
      DateTime.parse(iso).toUtc().millisecondsSinceEpoch;
}

/// Last write wins: true if [a] is a newer write than [b] by `updated_at`,
/// then by `device_id` (compared as lowercase text, which matches Postgres
/// uuid ordering). Equal stamps are the same write.
bool isNewerWrite(LocalRow a, LocalRow b) {
  final ua = a['updated_at']! as int, ub = b['updated_at']! as int;
  if (ua != ub) return ua > ub;
  final da = (a['device_id']! as String).toLowerCase();
  final db = (b['device_id']! as String).toLowerCase();
  return da.compareTo(db) > 0;
}

/// `db.bookmarks.synced()`: registers a Drift table for sync. An extension
/// (not the constructor) so the row type is taken from the table itself and
/// not widened by the list it is put in, which Drift's typed inserts need.
extension SyncTableRegistration<T extends Table, D> on TableInfo<T, D> {
  SyncTable<T, D> synced({bool Function(LocalRow row)? localOnly}) =>
      SyncTable<T, D>(this, localOnly: localOnly);
}
