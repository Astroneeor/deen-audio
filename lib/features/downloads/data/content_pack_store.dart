import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/content_pack.dart';

/// Reads and writes `content_packs`: which content packs are installed, in
/// which version, and their update-check / sync state.
class ContentPackStore {
  ContentPackStore(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Every installed pack, live.
  Stream<List<InstalledPack>> watchAll() =>
      (_db.select(_db.contentPacks)
            ..orderBy([(t) => OrderingTerm.asc(t.title)]))
          .map(_pack)
          .watch();

  Future<List<InstalledPack>> all() =>
      _db.select(_db.contentPacks).map(_pack).get();

  Future<InstalledPack?> get(String id) => (_db.select(
    _db.contentPacks,
  )..where((t) => t.id.equals(id))).map(_pack).getSingleOrNull();

  /// Records [id] as installed in [version] (replacing an earlier install);
  /// clears any pending update notice.
  Future<void> markInstalled({
    required String id,
    required String kind,
    required String title,
    required String version,
    required String attribution,
    required String sourceUrl,
    String? language,
    String? updateCheckUrl,
    String? syncToken,
  }) {
    final now = _now().toUtc();
    return _db
        .into(_db.contentPacks)
        .insertOnConflictUpdate(
          ContentPacksCompanion.insert(
            id: id,
            kind: kind,
            title: title,
            version: version,
            attribution: attribution,
            sourceUrl: sourceUrl,
            language: Value(language),
            updateCheckUrl: Value(updateCheckUrl),
            installedAt: now,
            checkedAt: Value(now),
            latestVersion: const Value(null),
            syncToken: Value(syncToken),
          ),
        );
  }

  /// Records an update check (or sync) at the current time.
  Future<void> markChecked(
    String id, {
    String? latestVersion,
    String? syncToken,
  }) =>
      (_db.update(_db.contentPacks)..where((t) => t.id.equals(id))).write(
        ContentPacksCompanion(
          checkedAt: Value(_now().toUtc()),
          latestVersion: Value(latestVersion),
          syncToken: syncToken == null
              ? const Value.absent()
              : Value(syncToken),
        ),
      );

  Future<void> remove(String id) =>
      (_db.delete(_db.contentPacks)..where((t) => t.id.equals(id))).go();

  static InstalledPack _pack(ContentPackRow r) => InstalledPack(
    id: r.id,
    kind: r.kind,
    title: r.title,
    language: r.language,
    version: r.version,
    attribution: r.attribution,
    sourceUrl: r.sourceUrl,
    updateCheckUrl: r.updateCheckUrl,
    installedAt: r.installedAt,
    checkedAt: r.checkedAt,
    latestVersion: r.latestVersion,
    syncToken: r.syncToken,
  );
}
