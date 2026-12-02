import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/playlists/data/playlist_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  late PlaylistRepository repo;
  late DateTime now;
  var ids = 0;

  setUp(() {
    db = testDatabase();
    now = DateTime.utc(2026, 12, 1, 9);
    repo = PlaylistRepository(
      db,
      SyncStamper(
        session: const LocalAuthSession(deviceId: 'device-1'),
        now: () => now,
        newId: () => 'id-${ids++}',
      ),
    );
  });
  tearDown(() => db.close());

  Future<List<String>> keys(String id) async =>
      (await repo.watchPlaylists().first)
          .firstWhere((p) => p.id == id)
          .trackKeys;

  test('create stamps a sync-ready row and lists it', () async {
    final id = await repo.create('  Morning  ');
    final lists = await repo.watchPlaylists().first;
    expect(lists.single.id, id);
    expect(lists.single.name, 'Morning');
    expect(lists.single.createdAt, now);
    final row = await db.select(db.playlists).getSingle();
    expect(row.updatedAt, now);
    expect(row.deviceId, 'device-1');
    expect(row.userId, isNull);
  });

  test('an empty name falls back to a default', () async {
    await repo.create('   ');
    expect((await repo.watchPlaylists().first).single.name, 'New playlist');
  });

  test('rename updates the name and the stamp', () async {
    final id = await repo.create('A');
    now = now.add(const Duration(minutes: 1));
    await repo.rename(id, 'B');
    final row = await db.select(db.playlists).getSingle();
    expect(row.name, 'B');
    expect(row.updatedAt, now);
  });

  test('tracks are appended in order; duplicates are allowed', () async {
    final id = await repo.create('A');
    await repo.addTracks(id, ['lib:a', 'lib:b']);
    await repo.addTracks(id, ['lib:a']);
    expect(await keys(id), ['lib:a', 'lib:b', 'lib:a']);
  });

  test('remove soft-deletes one entry', () async {
    final id = await repo.create('A');
    await repo.addTracks(id, ['lib:a', 'lib:b', 'lib:c']);
    final p = (await repo.watchPlaylists().first).single;
    now = now.add(const Duration(minutes: 1));
    await repo.removeItem(p.items[1].id);
    expect(await keys(id), ['lib:a', 'lib:c']);
    final gone = await (db.select(
      db.playlistItems,
    )..where((t) => t.id.equals(p.items[1].id))).getSingle();
    expect(gone.deletedAt, now);
    // Appending after a removal still goes to the end.
    await repo.addTracks(id, ['lib:d']);
    expect(await keys(id), ['lib:a', 'lib:c', 'lib:d']);
  });

  test('move reorders entries and stamps only the rows that moved', () async {
    final id = await repo.create('A');
    await repo.addTracks(id, ['lib:a', 'lib:b', 'lib:c', 'lib:d']);
    now = now.add(const Duration(minutes: 1));
    await repo.move(id, 3, 1);
    expect(await keys(id), ['lib:a', 'lib:d', 'lib:b', 'lib:c']);
    final rows = await db.select(db.playlistItems).get();
    final a = rows.firstWhere((r) => r.trackKey == 'lib:a');
    expect(a.updatedAt, isNot(now));
    final d = rows.firstWhere((r) => r.trackKey == 'lib:d');
    expect(d.updatedAt, now);
  });

  test('delete soft-deletes the playlist and its entries', () async {
    final id = await repo.create('A');
    await repo.addTracks(id, ['lib:a']);
    await repo.delete(id);
    expect(await repo.watchPlaylists().first, isEmpty);
    final items = await db.select(db.playlistItems).get();
    expect(items.every((r) => r.deletedAt != null), isTrue);
    expect((await db.select(db.playlists).getSingle()).deletedAt, now);
  });

  test('playlists are listed by name', () async {
    await repo.create('Zuhr');
    await repo.create('asr');
    await repo.create('Fajr');
    final names = [for (final p in await repo.watchPlaylists().first) p.name];
    expect(names, ['asr', 'Fajr', 'Zuhr']);
  });
}
