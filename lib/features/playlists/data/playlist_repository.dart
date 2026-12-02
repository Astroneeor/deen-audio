import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/playlist.dart';
import '../../../core/sync/sync_stamper.dart';

/// Reads and writes user playlists (`playlists` + `playlist_items`).
///
/// Every write is sync-stamped through [SyncStamper]; nothing is ever hard
/// deleted (rows get `deleted_at`), so deletions can travel to other devices.
/// Entries reference tracks by track key, never by a local row id.
class PlaylistRepository {
  PlaylistRepository(this._db, this._stamper);

  final AppDatabase _db;
  final SyncStamper _stamper;

  static const defaultName = 'New playlist';

  /// Live playlists (sorted by name, case-insensitive), each with its live
  /// entries in order.
  Stream<List<Playlist>> watchPlaylists() {
    final lists = (_db.select(
      _db.playlists,
    )..where((t) => t.deletedAt.isNull())).watch();
    final items =
        (_db.select(_db.playlistItems)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.position)]))
            .watch();
    return Rx.combineLatest2(lists, items, _toPlaylists);
  }

  static List<Playlist> _toPlaylists(
    List<PlaylistRow> rows,
    List<PlaylistItemRow> items,
  ) {
    final byList = <String, List<PlaylistItem>>{};
    for (final i in items) {
      (byList[i.playlistId] ??= []).add(
        PlaylistItem(id: i.id, trackKey: i.trackKey),
      );
    }
    return [
      for (final r in rows)
        Playlist()
          ..id = r.id
          ..name = r.name
          ..createdAt = r.createdAt
          ..items = byList[r.id] ?? [],
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Creates a playlist and returns its id. A blank [name] becomes
  /// [defaultName].
  Future<String> create(String name) async {
    final id = _stamper.newId();
    final now = _stamper.nowUtc();
    await _db
        .into(_db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            id: id,
            updatedAt: now,
            deviceId: _stamper.deviceId,
            userId: Value(_stamper.userId),
            name: _clean(name),
            createdAt: now,
          ),
        );
    return id;
  }

  Future<void> rename(String id, String name) =>
      (_db.update(_db.playlists)..where((t) => t.id.equals(id))).write(
        PlaylistsCompanion(
          name: Value(_clean(name)),
          updatedAt: _now(),
          deviceId: _device(),
          userId: _user(),
        ),
      );

  /// Soft-deletes the playlist and all its entries.
  Future<void> delete(String id) => _db.transaction(() async {
    final gone = Value<DateTime?>(_stamper.nowUtc());
    await (_db.update(_db.playlists)..where((t) => t.id.equals(id))).write(
      PlaylistsCompanion(
        deletedAt: gone,
        updatedAt: _now(),
        deviceId: _device(),
        userId: _user(),
      ),
    );
    await (_db.update(
      _db.playlistItems,
    )..where((t) => t.playlistId.equals(id) & t.deletedAt.isNull())).write(
      PlaylistItemsCompanion(
        deletedAt: gone,
        updatedAt: _now(),
        deviceId: _device(),
        userId: _user(),
      ),
    );
  });

  /// Appends [trackKeys] to the end of playlist [id], in order.
  Future<void> addTracks(String id, List<String> trackKeys) =>
      _db.transaction(() async {
        final live = await _liveItems(id);
        var next = live.isEmpty ? 0 : live.last.position + 1;
        await _db.batch((b) {
          b.insertAll(_db.playlistItems, [
            for (final key in trackKeys)
              PlaylistItemsCompanion.insert(
                id: _stamper.newId(),
                updatedAt: _stamper.nowUtc(),
                deviceId: _stamper.deviceId,
                userId: Value(_stamper.userId),
                playlistId: id,
                position: next++,
                trackKey: key,
              ),
          ]);
        });
      });

  /// Soft-deletes one entry.
  Future<void> removeItem(String itemId) =>
      (_db.update(_db.playlistItems)..where((t) => t.id.equals(itemId))).write(
        PlaylistItemsCompanion(
          deletedAt: Value(_stamper.nowUtc()),
          updatedAt: _now(),
          deviceId: _device(),
          userId: _user(),
        ),
      );

  /// Moves the live entry at [from] so it ends up at [to], renumbering
  /// positions 0..n-1; only rows whose position changes are written.
  Future<void> move(String id, int from, int to) => _db.transaction(() async {
    final items = await _liveItems(id);
    if (from < 0 || from >= items.length || to < 0 || to >= items.length) {
      return;
    }
    items.insert(to, items.removeAt(from));
    await _db.batch((b) {
      for (var i = 0; i < items.length; i++) {
        if (items[i].position == i) continue;
        b.update(
          _db.playlistItems,
          PlaylistItemsCompanion(
            position: Value(i),
            updatedAt: _now(),
            deviceId: _device(),
            userId: _user(),
          ),
          where: (t) => t.id.equals(items[i].id),
        );
      }
    });
  });

  Future<List<PlaylistItemRow>> _liveItems(String id) =>
      (_db.select(_db.playlistItems)
            ..where((t) => t.playlistId.equals(id) & t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm(expression: t.position)]))
          .get();

  static String _clean(String name) =>
      name.trim().isEmpty ? defaultName : name.trim();

  Value<DateTime> _now() => Value(_stamper.nowUtc());
  Value<String> _device() => Value(_stamper.deviceId);
  Value<String?> _user() => Value(_stamper.userId);
}
