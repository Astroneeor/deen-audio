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

  group('claiming local rows on sign-in', () {
    test('rows made before sign-in get the account and are pushed', () async {
      await dev.bookmark('b1', 1, 1, at: utc(8));
      await dev.setting('s1', 'quran.fontSize', '30', at: utc(8));

      await dev.service.attachAccount(alice);
      await dev.service.sync();

      final local = (await dev.bookmarks()).single;
      expect(local.userId, alice);
      expect(local.updatedAt, utc(8), reason: 'claiming is not an edit');
      expect(remote.rows('bookmarks').keys, ['b1']);
      expect(remote.rows('settings').keys, ['s1']);
    });

    test('switching account starts over and pushes every local row',
        () async {
      // Synced with alice: devB's playlist was pulled.
      remote.seed('playlists',
          remoteRow('p1', iso(9), {'name': 'Mine', 'created_at': iso(9)}));
      await dev.service.attachAccount(alice);
      await dev.service.sync();

      // Signed in as bob on a fresh server space.
      final bobServer = FakeSyncRemote();
      dev.session.userId = 'user-bob';
      dev.service = dev.newService(remote: bobServer);
      await dev.service.attachAccount('user-bob');
      await dev.service.sync();

      expect(bobServer.rows('playlists')['p1']!['user_id'], 'user-bob');
      expect(await dev.cursors.accountUserId(), 'user-bob');
    });

    test('signing back into the same account keeps the cursors', () async {
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      final mark = await dev.cursors.pushMark('bookmarks');
      dev.session.userId = null; // signed out
      dev.session.userId = alice;
      await dev.service.attachAccount(alice);
      expect(await dev.cursors.pushMark('bookmarks'), isNotNull);
      expect((await dev.cursors.pushMark('bookmarks')).toString(),
          mark.toString());
    });

    test('rows written while signed out are pushed after sign-in', () async {
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      dev.session.userId = null;
      dev.clock = utc(12, 20);
      await dev.bookmark('later', 4, 4, at: utc(12, 20));
      expect(remote.rows('bookmarks'), isEmpty);
      await dev.service.sync(); // signed out: does nothing
      expect(remote.upserts['bookmarks'], isNull);

      dev.session.userId = alice;
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      expect(remote.rows('bookmarks').keys, ['later']);
      expect((await dev.bookmarks()).single.userId, alice);
    });

    test('after account deletion local rows stay, detached', () async {
      await dev.bookmark('b1', 1, 1);
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      await dev.service.detachAccount();
      expect((await dev.bookmarks()).single.userId, isNull);
      expect(await dev.cursors.accountUserId(), isNull);
      expect(await dev.cursors.pushMark('bookmarks'), isNull);
    });
  });

  group('cursors', () {
    test('persist across restarts: the next pull asks only for new rows',
        () async {
      remote.seed('bookmarks', remoteRow('r1', iso(9),
          {'surah_number': 1, 'ayah_number': 1}));
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      final cursor = await dev.cursors.pullCursor('bookmarks');
      expect(cursor, isNotNull);

      dev.service = dev.newService(); // app restart
      remote.pulls.clear();
      remote.upserts.clear();
      await dev.service.sync();

      final pull = remote.pulls.firstWhere((p) => p.table == 'bookmarks');
      expect(pull.since, cursor!.subtract(const Duration(minutes: 1)));
      expect(remote.upserts, isEmpty, reason: 'nothing changed locally');
    });

    test('pull pages through more rows than one page', () async {
      for (var i = 1; i <= 5; i++) {
        remote.seed('bookmarks', remoteRow('r$i', iso(9),
            {'surah_number': 1, 'ayah_number': i}));
      }
      dev.pullPageSize = 2;
      dev.service = dev.newService();
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      expect((await dev.bookmarks()).length, 5);
      expect(remote.pulls.where((p) => p.table == 'bookmarks').length, 3);
    });

    test('a clock that went back behind the push mark re-sends everything',
        () async {
      await dev.bookmark('b1', 1, 1, at: utc(12));
      await dev.service.attachAccount(alice);
      await dev.service.sync();
      dev.clock = utc(6); // clock jumped back
      await dev.bookmark('b2', 1, 2, at: utc(6));
      await dev.service.sync();
      expect(remote.rows('bookmarks').keys, containsAll(['b1', 'b2']));
    });
  });
}
