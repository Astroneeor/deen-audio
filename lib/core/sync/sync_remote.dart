/// One row as it travels to and from the server: column name (snake_case,
/// the same on both sides) to JSON value. Timestamps are ISO-8601 UTC text.
typedef SyncRow = Map<String, Object?>;

/// The server side of sync, as seen by the sync service. The production
/// implementation talks to the self-hosted Supabase (`SupabaseSyncRemote`);
/// tests use an in-memory fake with the same rules as the SQL migrations.
abstract class SyncRemote {
  /// Inserts or updates [rows] (matched by `id`) and returns every row as it
  /// is stored afterwards. A stale row (not newer by `updated_at`, then
  /// `device_id`) is not applied: the server's newer row comes back instead.
  ///
  /// Throws [SyncConflictException] when a row clashes with another row's
  /// natural key (for example the same bookmark created on two devices), and
  /// [SyncForbiddenException] when the server's access rules refuse a row
  /// (its id is already another account's row). Nothing of a refused batch
  /// is stored.
  Future<List<SyncRow>> upsert(String table, List<SyncRow> rows);

  /// Rows of [table] whose `server_updated_at` is after [since] (all rows if
  /// null), ordered by (`server_updated_at`, `id`), at most [limit]. With
  /// [afterId], rows at exactly [since] with a larger id are included too
  /// (keyset paging).
  Future<List<SyncRow>> changedSince(
    String table, {
    DateTime? since,
    String? afterId,
    required int limit,
  });
}

/// A pushed row clashes with a different row's natural key on the server.
/// The service pulls (which merges the two rows locally) and pushes again.
class SyncConflictException implements Exception {
  const SyncConflictException(this.table);
  final String table;
  @override
  String toString() => 'SyncConflictException($table)';
}

/// The server's access rules refused a pushed row (Postgres 42501). Usually
/// its id already belongs to another account's row (this device was used
/// with that account before): the service sends such rows again under a new
/// id. If the server still refuses (for example the account has no rights on
/// the table at all), the sync fails with this and trying again cannot
/// help: the scheduler stops retrying until the user asks.
class SyncForbiddenException implements Exception {
  const SyncForbiddenException(this.table);
  final String table;
  @override
  String toString() =>
      'The sync server refused changes to $table for this account.';
}

/// The server could not be reached (offline, DNS, timeout, 5xx). Nothing
/// was lost: cursors only move after a successful step, so a later sync
/// picks up where this one stopped.
class SyncNetworkException implements Exception {
  const SyncNetworkException(this.message);
  final String message;
  @override
  String toString() => 'SyncNetworkException: $message';
}

/// The server rejected the session (expired or revoked). The user has to
/// sign in again; local data is untouched.
class SyncAuthException implements Exception {
  const SyncAuthException(this.message);
  final String message;
  @override
  String toString() => 'SyncAuthException: $message';
}
