import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_stamper.dart';

/// Hadith bookmarks (sync-ready `hadith_bookmarks`): toggled by hadith key,
/// soft-deleted, stamped through [SyncStamper].
class HadithBookmarkRepository {
  HadithBookmarkRepository(this._db, this._stamper);

  final AppDatabase _db;
  final SyncStamper _stamper;

  /// Live bookmarked hadith keys, most recently saved first.
  Stream<List<String>> watchKeys() =>
      (_db.select(_db.hadithBookmarks)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .map((r) => r.hadithKey)
          .watch();

  /// Saves [hadithKey], or removes it when saved (reviving the same row when
  /// it is saved again).
  Future<void> toggle(String hadithKey) => _db.transaction(() async {
    final existing = await (_db.select(
      _db.hadithBookmarks,
    )..where((t) => t.hadithKey.equals(hadithKey))).getSingleOrNull();
    final now = _stamper.nowUtc();
    final stamp = HadithBookmarksCompanion(
      updatedAt: Value(now),
      deletedAt: Value(
        existing == null || existing.deletedAt != null ? null : now,
      ),
      deviceId: Value(_stamper.deviceId),
      userId: Value(_stamper.userId),
    );
    if (existing == null) {
      await _db
          .into(_db.hadithBookmarks)
          .insert(
            stamp.copyWith(
              id: Value(_stamper.newId()),
              hadithKey: Value(hadithKey),
            ),
          );
    } else {
      await (_db.update(
        _db.hadithBookmarks,
      )..where((t) => t.id.equals(existing.id))).write(stamp);
    }
  });
}
