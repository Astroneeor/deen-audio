import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_stamper.dart';

/// Writes per-track user state (`track_states`: favourite, last played),
/// sync-stamped, keyed by track key. Used by [LibraryRepository].
class TrackStateWriter {
  TrackStateWriter(this._db, this._stamper);

  final AppDatabase _db;
  final SyncStamper _stamper;

  /// Live, non-deleted state rows by track key.
  Stream<Map<String, TrackStateRow>> watch() =>
      (_db.select(_db.trackStates)..where((t) => t.deletedAt.isNull()))
          .watch()
          .map((rows) => {for (final r in rows) r.trackKey: r});

  /// Flips the stored favourite flag of [key]; returns the new value. The
  /// current value is read inside the write transaction, so a stale caller
  /// cannot cause a wrong write.
  Future<bool> toggleFavorite(String key) async =>
      (await _write(key, isFavorite: (e) => !(e?.isFavorite ?? false)))!;

  /// Stores [favourite] for [key] (no-op write stamps are still made).
  Future<void> setFavorite(String key, bool favourite) =>
      _write(key, isFavorite: (_) => favourite);

  /// Records a play of [key] now; returns the stored time.
  Future<DateTime> markPlayed(String key) async {
    final at = _stamper.nowUtc();
    await _write(key, lastPlayed: at);
    return at;
  }

  /// Creates or updates (reviving if soft-deleted) the state row of [key].
  ///
  /// [isFavorite] computes the new flag from the stored row (null if none or
  /// a tombstone, whose old state is dropped: revival starts from defaults);
  /// its result is returned, or null when not given.
  Future<bool?> _write(
    String key, {
    bool Function(TrackStateRow? existing)? isFavorite,
    DateTime? lastPlayed,
  }) =>
      _db.transaction(() async {
        final existing = await (_db.select(_db.trackStates)
              ..where((t) => t.trackKey.equals(key)))
            .getSingleOrNull();
        final revive = existing != null && existing.deletedAt != null;
        final favourite = isFavorite?.call(revive ? null : existing);
        final stamp = TrackStatesCompanion(
          isFavorite: favourite != null
              ? Value(favourite)
              : revive
                  ? const Value(false)
                  : const Value.absent(),
          lastPlayed: lastPlayed != null
              ? Value(lastPlayed)
              : revive
                  ? const Value(null)
                  : const Value.absent(),
          updatedAt: Value(_stamper.nowUtc()),
          deletedAt: const Value(null),
          deviceId: Value(_stamper.deviceId),
          userId: Value(_stamper.userId),
        );
        if (existing == null) {
          await _db.into(_db.trackStates).insert(stamp.copyWith(
                id: Value(_stamper.newId()),
                trackKey: Value(key),
              ));
        } else {
          await (_db.update(_db.trackStates)
                ..where((t) => t.id.equals(existing.id)))
              .write(stamp);
        }
        return favourite;
      });
}
