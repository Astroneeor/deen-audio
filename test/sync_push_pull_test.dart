import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_sync_remote.dart';
import 'support/sync_harness.dart';

void main() {
  late FakeSyncRemote remote;
  late SyncDevice dev;

  setUp(() {
    remote = FakeSyncRemote();
    dev = SyncDevice(remote);
  });
  tearDown(() => dev.close());

  test('push sends local rows with the account and ISO UTC times', () async {
    await dev.bookmark('b1', 2, 255, at: utc(10));
    await dev.service.sync();

    final row = remote.rows('bookmarks')['b1']!;
    expect(row['user_id'], alice);
    expect(row['device_id'], devA);
    expect(row['updated_at'], '2026-12-01T10:00:00.000Z');
    expect(row['surah_number'], 2);
    expect(row['deleted_at'], isNull);
  });

  test('pull brings other devices\' rows in with local types', () async {
    remote.seed('playlists', remoteRow('p1', iso(9),
        {'name': 'Morning', 'created_at': iso(8)}));
    remote.seed('playlist_items', remoteRow('i1', iso(9),
        {'playlist_id': 'p1', 'position': 0, 'track_key': 'dl:x'}));
    remote.seed('track_states', remoteRow('t1', iso(9),
        {'track_key': 'dl:x', 'is_favorite': true, 'last_played': iso(7)}));

    await dev.service.sync();

    final p = await dev.db.select(dev.db.playlists).getSingle();
    expect(p.name, 'Morning');
    expect(p.createdAt, utc(8));
    final s = await dev.db.select(dev.db.trackStates).getSingle();
    expect(s.isFavorite, isTrue);
    expect(s.lastPlayed, utc(7));
    expect(s.deviceId, devB);
    expect((await dev.db.select(dev.db.playlistItems).getSingle()).trackKey,
        'dl:x');
    // Rows pulled from devB are not echoed back.
    expect(remote.upserts['track_states'], isNull);
  });

  group('last write wins', () {
    test('a newer local edit beats the server row', () async {
      remote.seed('settings',
          remoteRow('s1', iso(9), {'key': 'quran.fontSize', 'value': '20'}));
      await dev.setting('s1', 'quran.fontSize', '32', at: utc(11));
      await dev.service.sync();
      expect(remote.rows('settings')['s1']!['value'], '32');
      final local = await dev.db.select(dev.db.settings).getSingle();
      expect(local.value, '32');
    });

    test('a newer server row beats the local edit', () async {
      await dev.setting('s1', 'quran.fontSize', '32', at: utc(9));
      remote.seed('settings',
          remoteRow('s1', iso(11), {'key': 'quran.fontSize', 'value': '20'}));
      await dev.service.sync();
      final local = await dev.db.select(dev.db.settings).getSingle();
      expect(local.value, '20');
      expect(remote.rows('settings')['s1']!['value'], '20');
    });

    test('equal times: the higher device id wins', () async {
      await dev.setting('s1', 'quran.fontSize', '32', at: utc(10));
      remote.seed('settings',
          remoteRow('s1', iso(10), {'key': 'quran.fontSize', 'value': '20'}));
      await dev.service.sync();
      // devB > devA
      expect((await dev.db.select(dev.db.settings).getSingle()).value, '20');
    });

    test('a pushed row that lost on the server takes the winner', () async {
      await dev.setting('s1', 'quran.fontSize', '32', at: utc(10));
      await dev.service.sync();
      await dev.setting('s1', 'quran.fontSize', '30', at: utc(10, 30));
      // devB writes a newer value after our pull but before our push.
      remote.beforeUpsert = (_) => remote.seed('settings',
          remoteRow('s1', iso(11), {'key': 'quran.fontSize', 'value': '24'}));
      await dev.service.push();
      expect((await dev.db.select(dev.db.settings).getSingle()).value, '24');
    });

    test('future client times are clamped and the clamp comes back', () async {
      await dev.bookmark('b1', 1, 1, at: DateTime.utc(2027, 6, 1));
      dev.clock = DateTime.utc(2027, 6, 1);
      await dev.service.sync();
      final local = (await dev.bookmarks()).single;
      expect(local.updatedAt.isBefore(DateTime.utc(2026, 12, 2)), isTrue);
    });
  });

  group('natural keys', () {
    test('the same bookmark from two devices converges on one id', () async {
      await dev.bookmark('mine', 2, 255, at: utc(10));
      remote.seed('bookmarks',
          remoteRow('theirs', iso(9), {'surah_number': 2, 'ayah_number': 255}));
      await dev.service.sync();
      final local = await dev.bookmarks();
      expect(local.map((b) => b.id), ['theirs']);
      expect(local.single.deviceId, devA, reason: 'local edit was newer');
      expect(remote.rows('bookmarks').keys, ['theirs']);
      expect(remote.rows('bookmarks')['theirs']!['device_id'], devA);
    });

    test('a clash found on push is pulled, merged and pushed', () async {
      await dev.service.sync();
      await dev.bookmark('mine', 3, 3, at: utc(12, 5));
      var once = true;
      remote.beforeUpsert = (_) {
        if (!once) return;
        once = false;
        remote.seed('bookmarks', remoteRow('theirs', iso(12, 1),
            {'surah_number': 3, 'ayah_number': 3}));
      };
      await dev.service.sync();
      expect((await dev.bookmarks()).map((b) => b.id), ['theirs']);
      expect(remote.rows('bookmarks').length, 1);
    });
  });

  group('tombstones', () {
    test('a local soft delete reaches the server', () async {
      await dev.bookmark('b1', 1, 2, at: utc(10));
      await dev.service.sync();
      dev.clock = utc(12, 10);
      await dev.bookmark('b1', 1, 2, at: utc(12, 10), deletedAt: utc(12, 10));
      await dev.service.sync();
      expect(remote.rows('bookmarks')['b1']!['deleted_at'],
          '2026-12-01T12:10:00.000Z');
    });

    test('a server tombstone hides the local row', () async {
      await dev.bookmark('b1', 1, 2, at: utc(10));
      await dev.service.sync();
      remote.seed('bookmarks', remoteRow('b1', iso(12, 30),
          {'surah_number': 1, 'ayah_number': 2},
          deletedAt: iso(12, 30)));
      await dev.service.sync();
      expect((await dev.bookmarks()).single.deletedAt, utc(12, 30));
    });
  });

  test('local-only settings (prayer location) never leave the device',
      () async {
    await dev.setting('s1', 'prayer.location', '{"lat":1}');
    await dev.setting('s2', 'quran.fontSize', '28');
    await dev.service.sync();
    expect(remote.rows('settings').keys, ['s2']);
  });

  test('offline: status says so, nothing is lost, the retry pushes', () async {
    await dev.bookmark('b1', 1, 1, at: utc(11));
    remote.offline = true;
    final seen = <SyncStatus>[];
    final sub = dev.service.status.listen(seen.add);
    await expectLater(dev.service.sync(), throwsA(anything));
    expect(dev.service.currentStatus, SyncStatus.offline);
    expect(await dev.cursors.pushMark('bookmarks'), isNull);
    expect(await dev.cursors.lastSyncedAt(), isNull);

    remote.offline = false;
    await dev.service.sync();
    expect(remote.rows('bookmarks').keys, ['b1']);
    expect(dev.service.currentStatus, SyncStatus.idle);
    expect(await dev.cursors.lastSyncedAt(), utc(12));
    await sub.cancel();
    expect(seen, containsAllInOrder(
        [SyncStatus.syncing, SyncStatus.offline, SyncStatus.idle]));
  });
}
