import '../database/device_settings_repository.dart';
import 'local_sync_store.dart';

/// Device-local sync bookkeeping, kept in `device_settings` (never synced):
/// per-table pull and push cursors, the account this device last synced
/// with, the last successful sync time, and new row ids not yet accepted.
class SyncCursors {
  SyncCursors(this._device);

  final DeviceSettingsRepository _device;

  static const accountKey = 'sync.account.userId';
  static const lastSyncedKey = 'sync.lastSyncedAt';
  static String _pullKey(String table) => 'sync.pull.$table';
  static String _pushKey(String table) => 'sync.push.$table';

  /// Server time (`server_updated_at`) of the newest row pulled, or null if
  /// this table was never pulled for the current account.
  Future<DateTime?> pullCursor(String table) async {
    final s = await _device.read(_pullKey(table));
    return s == null || s.isEmpty ? null : DateTime.parse(s).toUtc();
  }

  Future<void> setPullCursor(String table, DateTime at) =>
      _device.write(_pullKey(table), at.toUtc().toIso8601String());

  /// The last row pushed, or null if nothing was pushed yet for the current
  /// account (then every local row is pushed).
  Future<PushMark?> pushMark(String table) async =>
      PushMark.parse(await _device.read(_pushKey(table)));

  Future<void> setPushMark(String table, PushMark mark) =>
      _device.write(_pushKey(table), mark.toString());

  Future<void> clearPushMark(String table) => _device.remove(_pushKey(table));

  static String _rekeyKey(String user, String table, String id) =>
      'sync.rekey.$user.$table.$id';

  /// The new id chosen for [user]'s row [id] of [table] whose own id the
  /// server refused: the one remembered from an earlier try, or a fresh one
  /// from [orElse], which is remembered. Sending the same id again after a
  /// lost answer or a refusal cannot make a second copy on the server.
  Future<String> rekeyId(
    String user,
    String table,
    String id, {
    required String Function() orElse,
  }) async {
    final key = _rekeyKey(user, table, id);
    final earlier = await _device.read(key);
    if (earlier != null && earlier.isNotEmpty) return earlier;
    final fresh = orElse();
    await _device.write(key, fresh);
    return fresh;
  }

  /// Forgets the new id once the local row has taken it.
  Future<void> clearRekeyId(String user, String table, String id) =>
      _device.remove(_rekeyKey(user, table, id));

  /// Forgets both cursors of [tables]: the next sync pulls everything and
  /// pushes every local row.
  Future<void> reset(Iterable<String> tables) async {
    for (final t in tables) {
      await _device.remove(_pullKey(t));
      await _device.remove(_pushKey(t));
    }
    await _device.remove(lastSyncedKey);
  }

  /// The account this device's cursors belong to.
  Future<String?> accountUserId() async {
    final s = await _device.read(accountKey);
    return s == null || s.isEmpty ? null : s;
  }

  Future<void> setAccountUserId(String? userId) => userId == null
      ? _device.remove(accountKey)
      : _device.write(accountKey, userId);

  Future<DateTime?> lastSyncedAt() async {
    final s = await _device.read(lastSyncedKey);
    return s == null || s.isEmpty ? null : DateTime.parse(s).toUtc();
  }

  Future<void> setLastSyncedAt(DateTime at) =>
      _device.write(lastSyncedKey, at.toUtc().toIso8601String());
}
