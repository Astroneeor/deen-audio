/// State of synchronisation with the server.
/// * disabled: no account (or no server configured); nothing syncs.
/// * idle: signed in, last sync succeeded (or none ran yet).
/// * syncing: a sync is running.
/// * offline: the server could not be reached; retried with backoff.
/// * error: the server refused (for example the session expired).
enum SyncStatus { disabled, idle, syncing, offline, error }

/// Pushes local changes to, and pulls remote changes from, a sync server.
/// Repositories never call this; the account controller and the sync
/// scheduler do, reading rows changed since the last sync by `updated_at`.
abstract class SyncService {
  Future<void> push();
  Future<void> pull();
  Stream<SyncStatus> get status;
}

/// Sync while signed out or without a server: does nothing, always
/// [SyncStatus.disabled].
class NoopSyncService implements SyncService {
  const NoopSyncService();

  @override
  Future<void> push() async {}

  @override
  Future<void> pull() async {}

  @override
  Stream<SyncStatus> get status => Stream.value(SyncStatus.disabled);
}
