import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/content_pack.dart';
import '../../../core/providers/foundation_providers.dart';
import '../../hadith/data/hadeethenc_categories.dart';
import '../../hadith/data/hadith_importer.dart';
import '../data/catalog.dart';
import '../data/content_pack_installer.dart';
import '../data/content_pack_store.dart';
import '../data/content_updates.dart';
import '../data/download_service.dart';
import 'download_providers.dart';

/// Provides the [ContentPackStore] over `content_packs`.
final contentPackStoreProvider = Provider<ContentPackStore>(
  (ref) => ContentPackStore(ref.watch(appDatabaseProvider)),
);

/// Provides the [HadithImporter] that writes hadith collections.
final hadithImporterProvider = Provider<HadithImporter>(
  (ref) => HadithImporter(ref.watch(appDatabaseProvider)),
);

/// Provides the [ContentPackInstaller] that imports downloaded content packs
/// (parsing on a background isolate).
final contentPackInstallerProvider = Provider<ContentPackInstaller>((ref) {
  final installer = ContentPackInstaller(
    files: ref.watch(fileStoreProvider),
    hadith: ref.watch(hadithImporterProvider),
    store: ref.watch(contentPackStoreProvider),
    categories: () => HadeethEncCategoryFetcher(
      client: ref.read(downloadHttpClientProvider),
    ),
  );
  ref.onDispose(installer.dispose);
  return installer;
});

/// Provides imports in progress (or just finished / failed), by pack id.
final installProgressProvider = StreamProvider<Map<String, InstallProgress>>(
  (ref) => ref.watch(contentPackInstallerProvider).progress,
);

/// Provides one pack's import progress, or null when none ran this session.
final packInstallProgressProvider = Provider.family<InstallProgress?, String>(
  (ref, packId) => ref.watch(installProgressProvider).valueOrNull?[packId],
);

/// Provides the installed content packs (live).
final installedPacksProvider = StreamProvider<List<InstalledPack>>(
  (ref) => ref.watch(contentPackStoreProvider).watchAll(),
);

/// Provides one installed pack, or null when it is not installed.
final installedPackProvider = Provider.family<InstalledPack?, String>(
  (ref, id) => ref
      .watch(installedPacksProvider)
      .valueOrNull
      ?.where((p) => p.id == id)
      .firstOrNull,
);

/// Provides update checks and updates for content packs (user-initiated).
final contentUpdatesProvider = Provider<ContentUpdates>(
  (ref) => ContentUpdates(
    client: ref.watch(downloadHttpClientProvider),
    files: ref.watch(fileStoreProvider),
    store: ref.watch(contentPackStoreProvider),
    installer: ref.watch(contentPackInstallerProvider),
  ),
);

/// What a downloaded content pack card or screen can ask for.
class ContentPackActions {
  ContentPackActions(this._ref);

  final Ref _ref;

  /// Re-runs the import of a pack whose file is downloaded (after a failed
  /// or interrupted import).
  Future<void> reinstall(CatalogPack pack) => _ref
      .read(contentPackInstallerProvider)
      .install(pack, DownloadService.pathFor(pack, pack.files.single));

  /// Checks the pack's source for a newer version.
  Future<UpdateCheck> checkForUpdate(InstalledPack pack) =>
      _ref.read(contentUpdatesProvider).check(pack);

  /// Installs [version] of [pack].
  Future<void> update(CatalogPack pack, String version) =>
      _ref.read(contentUpdatesProvider).update(pack, version);
}

/// Provides [ContentPackActions].
final contentPackActionsProvider = Provider<ContentPackActions>(
  (ref) => ContentPackActions(ref),
);
