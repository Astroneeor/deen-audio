import 'package:deen_audio/core/sync/sync_remote.dart';

/// In-memory stand-in for the self-hosted Supabase, with the same rules as
/// supabase/migrations (sync_before_write): server_updated_at from the
/// server clock, future client times clamped, last write wins on
/// (updated_at, device_id), natural keys unique per user, and row-level
/// security: a user only sees their own rows, and an upsert onto an id that
/// is another user's row is refused (Postgres error 42501).
class FakeSyncRemote implements SyncRemote {
  FakeSyncRemote({DateTime? serverNow})
      : serverNow = serverNow ?? DateTime.utc(2026, 12, 1, 12);

  /// Advances by 1 ms on every accepted write.
  DateTime serverNow;

  /// When true every call throws [SyncNetworkException].
  bool offline = false;

  /// The signed-in user: pulls return only this user's rows. Null (the
  /// default, for single-account tests) returns every row.
  String? signedInAs;

  /// Ids the server refuses whoever sends them (a policy that re-keying
  /// cannot satisfy).
  final refuseIds = <String>{};

  /// When true every upsert is refused, whatever its id.
  bool refuseAll = false;

  /// Called before each upsert is applied (to simulate another device
  /// writing in between).
  void Function(String table)? beforeUpsert;

  final tables = <String, Map<String, SyncRow>>{};
  final upserts = <String, List<List<SyncRow>>>{};
  final pulls = <({String table, DateTime? since, String? afterId})>[];

  static const naturalKeys = {
    'bookmarks': ['surah_number', 'ayah_number'],
    'settings': ['key'],
    'track_states': ['track_key'],
  };

  Map<String, SyncRow> rows(String table) => tables.putIfAbsent(table, () => {});

  /// Puts a row on the server as if another device had pushed it.
  SyncRow seed(String table, SyncRow row) {
    final stored = {...row, 'server_updated_at': _tick()};
    rows(table)[row['id']! as String] = stored;
    return stored;
  }

  String _tick() {
    serverNow = serverNow.add(const Duration(milliseconds: 1));
    return serverNow.toIso8601String();
  }

  static DateTime _t(Object? iso) => DateTime.parse(iso! as String);

  static bool _newer(SyncRow a, SyncRow b) {
    final ua = _t(a['updated_at']), ub = _t(b['updated_at']);
    if (ua != ub) return ua.isAfter(ub);
    return (a['device_id']! as String).compareTo(b['device_id']! as String) > 0;
  }

  @override
  Future<List<SyncRow>> upsert(String table, List<SyncRow> incoming) async {
    if (offline) throw const SyncNetworkException('offline');
    beforeUpsert?.call(table);
    upserts.putIfAbsent(table, () => []).add(incoming);
    final store = rows(table);
    final key = naturalKeys[table];
    // Validate the whole batch first: Postgres rolls it back on a clash.
    for (final r in incoming) {
      final old = store[r['id']];
      if (refuseAll ||
          refuseIds.contains(r['id']) ||
          (old != null && old['user_id'] != r['user_id'])) {
        throw SyncForbiddenException(table);
      }
    }
    if (key != null) {
      for (final r in incoming) {
        final clash = store.values.any((s) =>
            s['id'] != r['id'] &&
            s['user_id'] == r['user_id'] &&
            key.every((k) => s[k] == r[k]));
        if (clash) throw SyncConflictException(table);
      }
    }
    final out = <SyncRow>[];
    for (final r in incoming) {
      final row = {...r};
      final limit = serverNow.add(const Duration(minutes: 5));
      if (_t(row['updated_at']).isAfter(limit)) {
        row['updated_at'] = serverNow.toIso8601String();
      }
      final old = store[row['id']];
      if (old != null && !_newer(row, old)) {
        out.add(old);
        continue;
      }
      row['server_updated_at'] = _tick();
      store[row['id']! as String] = row;
      out.add(row);
    }
    return out;
  }

  @override
  Future<List<SyncRow>> changedSince(
    String table, {
    DateTime? since,
    String? afterId,
    required int limit,
  }) async {
    if (offline) throw const SyncNetworkException('offline');
    pulls.add((table: table, since: since, afterId: afterId));
    final all = rows(table).values.where((r) {
      if (signedInAs != null && r['user_id'] != signedInAs) return false;
      if (since == null) return true;
      final at = _t(r['server_updated_at']);
      if (at.isAfter(since)) return true;
      return afterId != null &&
          at == since &&
          (r['id']! as String).compareTo(afterId) > 0;
    }).toList()
      ..sort((a, b) {
        final c = _t(a['server_updated_at']).compareTo(_t(b['server_updated_at']));
        return c != 0 ? c : (a['id']! as String).compareTo(b['id']! as String);
      });
    return all.take(limit).toList();
  }
}
