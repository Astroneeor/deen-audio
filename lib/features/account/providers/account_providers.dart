import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/foundation_providers.dart';
import '../../../core/sync/local_sync_store.dart';
import '../../../core/sync/supabase/supabase_account_gateway.dart';
import '../../../core/sync/supabase_sync_service.dart';
import '../../../core/sync/sync_cursors.dart';
import '../../../core/sync/sync_registry.dart';
import '../data/account_controller.dart';
import '../data/account_state.dart';

/// Provides how a configured server becomes a backend (sign-in + sync
/// endpoint): the self-hosted Supabase in the app, fakes in tests.
final accountBackendFactoryProvider = Provider<BackendFactory>((ref) {
  final device = ref.watch(deviceSettingsRepositoryProvider);
  return (config) => supabaseBackend(config.url, config.anonKey, device);
});

/// Provides how the sync service is built for a backend's sync endpoint,
/// over every registered sync table.
final syncServiceFactoryProvider = Provider<ServiceFactory>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final device = ref.watch(deviceSettingsRepositoryProvider);
  final session = ref.watch(authSessionProvider);
  return (remote) => SupabaseSyncService(
        store: LocalSyncStore(db),
        remote: remote,
        tables: syncTables(db),
        cursors: SyncCursors(device),
        session: session,
      );
});

/// Provides a signal whenever a synced table is written (by the user or by
/// sync itself); the scheduler debounces it into a push.
final syncLocalChangesProvider = Provider<Stream<void>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final tables = [for (final t in syncTables(db)) t.table];
  return db.tableUpdates(TableUpdateQuery.onAllTables(tables));
});

/// Provides the optional account: server, sign-in state, sync status and
/// the actions of Settings → Account. Read once at startup by
/// AccountSyncScope so background sync starts with the app.
final accountControllerProvider =
    StateNotifierProvider<AccountController, AccountState>(
  (ref) => AccountController(
    device: ref.watch(deviceSettingsRepositoryProvider),
    session: ref.watch(authSessionProvider),
    backendFactory: ref.watch(accountBackendFactoryProvider),
    serviceFactory: ref.watch(syncServiceFactoryProvider),
    localChanges: ref.watch(syncLocalChangesProvider),
  ),
);

/// Provides the sync server compiled into this build (the `DEEN_SYNC_URL`
/// and `DEEN_SYNC_ANON_KEY` dart-defines), unconfigured when there is none.
/// With one, signing in asks only for an email address.
final builtInSyncServerProvider =
    Provider<SyncServerConfig>((ref) => SyncServerConfig.defaults);

/// Provides the current time for "last synced 5 min ago"; tests pin it.
final accountClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);
