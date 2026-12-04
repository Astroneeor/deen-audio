import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/content_pack.dart';
import '../../../core/network/quran_foundation/qf_auth.dart';
import '../../../core/network/quran_foundation/qf_client.dart';
import '../../../core/network/quran_foundation/qf_config.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../downloads/providers/content_providers.dart';
import '../../downloads/providers/download_providers.dart';
import '../data/qf/qf_content_store.dart';
import '../data/qf/qf_content_sync.dart';

/// Quran Foundation API settings from `--dart-define` (see [QfConfig]).
final qfConfigProvider = Provider<QfConfig>((_) => QfConfig.fromEnvironment());

/// Whether Quran.com content can be fetched in this build. A browser needs
/// the owner's proxy: the token endpoint refuses cross-origin requests, and
/// a client secret must never ship in JavaScript.
final qfAvailableProvider = Provider<bool>((ref) {
  final config = ref.watch(qfConfigProvider);
  final web = ref.watch(platformCapabilitiesProvider).isWeb;
  return config.isConfigured && (!web || config.viaProxy);
});

/// Access tokens for the Quran Foundation API (none through a proxy).
final qfAuthProvider = Provider<QfAuth>(
  (ref) => QfAuth(
    client: ref.watch(downloadHttpClientProvider),
    config: ref.watch(qfConfigProvider),
  ),
);

/// The Quran Foundation Content API client.
final qfClientProvider = Provider<QfClient>(
  (ref) => QfClient(
    client: ref.watch(downloadHttpClientProvider),
    auth: ref.watch(qfAuthProvider),
  ),
);

/// Offline Quran Foundation content (translations, tafsir, word-by-word).
final qfContentStoreProvider = Provider<QfContentStore>(
  (ref) => QfContentStore(ref.watch(appDatabaseProvider)),
);

/// Downloads and Content Sync for Quran Foundation resources.
final qfContentSyncProvider = Provider<QfContentSync>(
  (ref) => QfContentSync(
    client: ref.watch(qfClientProvider),
    content: ref.watch(qfContentStoreProvider),
    packs: ref.watch(contentPackStoreProvider),
  ),
);

/// Installed Quran Foundation resources of [kind] (`quranTranslation`,
/// `tafsir`, `wordByWord`), live.
final qfInstalledProvider = Provider.family<List<InstalledPack>, String>(
  (ref, kind) => [
    for (final p in ref.watch(installedPacksProvider).valueOrNull ?? const [])
      if (p.kind == kind && QfContentSync.parsePackId(p.id) != null) p,
  ],
);

/// Whether the user opened the Quran.com shelf (only then are the lists of
/// downloadable resources fetched).
final qfBrowseProvider = StateProvider<bool>((_) => false);

/// The downloadable resources of a group, fetched when the shelf is open.
final qfResourcesProvider = FutureProvider.autoDispose
    .family<List<QfResource>, QfGroup>(
      (ref, group) => ref.watch(qfClientProvider).listResources(group),
    );

/// Pack ids being downloaded or synced right now, and the last error.
typedef QfBusy = ({Set<String> busy, String? error});

/// Runs the user's Quran.com actions and tracks which are in flight.
class QfActions extends StateNotifier<QfBusy> {
  QfActions(this._sync) : super((busy: const {}, error: null));

  final QfContentSync _sync;

  Future<void> install(QfResource r) =>
      _track(r.packId, () => _sync.install(r));

  Future<void> remove(String packId) =>
      _track(packId, () => _sync.remove(packId));

  /// Syncs every downloaded resource now.
  Future<void> syncNow() => _track('sync', () => _sync.syncDue(force: true));

  /// The weekly sync the terms require; quiet when nothing is due.
  Future<void> syncIfDue() => _track('sync', () => _sync.syncDue());

  Future<void> _track(String id, Future<Object?> Function() run) async {
    if (!mounted || state.busy.contains(id)) return;
    state = (busy: {...state.busy, id}, error: null);
    String? error;
    try {
      await run();
    } catch (e, st) {
      developer.log(
        'Quran.com $id failed',
        name: 'qf',
        error: e,
        stackTrace: st,
      );
      error = '$e';
    }
    if (!mounted) return;
    state = (busy: {...state.busy}..remove(id), error: error);
  }
}

/// The Quran.com actions and their in-flight state.
final qfActionsProvider = StateNotifierProvider<QfActions, QfBusy>(
  (ref) => QfActions(ref.watch(qfContentSyncProvider)),
);

/// At launch: if Quran.com resources were downloaded (the user's consent to
/// keeping them, which the terms tie to a sync at least every 7 days) and
/// the last sync is a week old, syncs them once in the background. Created
/// once, so rebuilds that read it schedule nothing more.
final qfWeeklySyncProvider = Provider<void>((ref) {
  if (!ref.watch(qfAvailableProvider)) return;
  final actions = ref.read(qfActionsProvider.notifier);
  final timer = Timer(const Duration(seconds: 5), actions.syncIfDue);
  ref.onDispose(timer.cancel);
});

/// Starts [qfWeeklySyncProvider] (call from the app root's build).
void startQfWeeklySync(WidgetRef ref) => ref.read(qfWeeklySyncProvider);
