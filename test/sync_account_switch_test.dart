// A second account signs in on a device that already synced with another
// one, against the same server. The fake server enforces row-level security
// like the real one: users see only their rows, and an upsert onto another
// user's row id is refused.
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/sync/sync_remote.dart';
import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_sync_remote.dart';
import 'support/sync_harness.dart';

const bob = 'user-bob';

void main() {
  late FakeSyncRemote remote;
  late SyncDevice dev;

  setUp(() {
    remote = FakeSyncRemote()..signedInAs = alice;
    dev = SyncDevice(remote);
  });
  tearDown(() => dev.close());

  /// Alice uses the device: one bookmark and one setting made here and
  /// pushed, one playlist (with an item) pulled from her other device.
  Future<void> aliceSyncs() async {
    remote.seed('playlists',
        remoteRow('p1', iso(9), {'name': 'Mine', 'created_at': iso(9)}));
    remote.seed(
        'playlist_items',
        remoteRow('i1', iso(9),
            {'playlist_id': 'p1', 'position': 0, 'track_key': 'lib:a.mp3'}));
    await dev.service.attachAccount(alice);
    await dev.bookmark('b1', 2, 255, at: utc(8), userId: alice);
    await dev.setting('s1', 'theme', '"sepia"', at: utc(8));
    await dev.service.sync();
    expect(remote.rows('bookmarks')['b1']!['user_id'], alice);
  }

  /// Signs out, then in as [user] (same device, same server).
  Future<int> signInAs(String user) async {
    dev.session.userId = null;
    remote.signedInAs = user;
    dev.session.userId = user;
    dev.service = dev.newService();
    return dev.service.attachAccount(user);
  }

  Map<String, Object?> rowsOf(String table, String user) => {
        for (final r in remote.rows(table).values)
          if (r['user_id'] == user) r['id']! as String: r,
      };

  test('the previous account\'s rows stay here, keep their owner and are '
      'not uploaded; sync works for the new account', () async {
    await aliceSyncs();
    final serverBefore = {
      for (final t in remote.tables.keys) t: {...remote.rows(t)},
    };

    final leftAlone = await signInAs(bob);
    expect(leftAlone, 4, reason: 'bookmark, setting, playlist, item');
    expect(await dev.cursors.pullCursor('bookmarks'), isNull);
    expect(await dev.cursors.pushMark('bookmarks'), isNull);
    remote.upserts.clear();
    await dev.service.sync();

    expect(dev.service.currentStatus, SyncStatus.idle);
    expect(remote.upserts, isEmpty, reason: 'nothing of bob\'s to send');
    for (final t in serverBefore.keys) {
      expect(remote.rows(t), serverBefore[t], reason: '$t unchanged');
    }
    expect((await dev.bookmarks()).single.userId, alice);
    expect((await dev.db.select(dev.db.playlists).get()).single.userId, alice);
    expect(await dev.cursors.accountUserId(), bob);
  });

  test('rows made while signed out go to the account that signs in next; '
      'the previous account\'s do not', () async {
    await aliceSyncs();
    dev.session.userId = null;
    await dev.bookmark('free', 3, 3, at: utc(12, 5));

    await signInAs(bob);
    await dev.service.sync();
    expect(rowsOf('bookmarks', bob).keys, ['free']);
    expect(rowsOf('bookmarks', alice).keys, ['b1']);
  });

  test('a row of the previous account that the new one edits becomes the '
      'new account\'s own row under a new id', () async {
    await aliceSyncs();
    await signInAs(bob);
    await dev.service.sync();

    // Bob changes the theme: the repository updates the row in place.
    dev.clock = utc(13);
    await (dev.db.update(dev.db.settings)..where((t) => t.id.equals('s1')))
        .write(SettingsCompanion(
      value: const Value('"layl"'),
      updatedAt: Value(utc(13)),
      userId: const Value(bob),
    ));
    await dev.service.sync();

    expect(dev.service.currentStatus, SyncStatus.idle);
    final alices = rowsOf('settings', alice);
    expect(alices.keys, ['s1']);
    expect((alices['s1']! as Map)['value'], '"sepia"', reason: 'untouched');
    final bobs = rowsOf('settings', bob);
    expect(bobs, hasLength(1));
    expect(bobs.keys.single, isNot('s1'));
    expect((bobs.values.single! as Map)['value'], '"layl"');
    final local = (await dev.db.select(dev.db.settings).get()).single;
    expect(local.id, bobs.keys.single);
    expect(local.userId, bob);

    // And it keeps syncing normally afterwards.
    remote.upserts.clear();
    await dev.service.sync();
    expect(remote.upserts, isEmpty);
  });

  test('a re-keyed playlist takes its items along', () async {
    await aliceSyncs();
    await signInAs(bob);
    dev.clock = utc(13);
    // Bob renames the playlist and adds a track of his own.
    await (dev.db.update(dev.db.playlists)..where((t) => t.id.equals('p1')))
        .write(PlaylistsCompanion(
      name: const Value('Ours'),
      updatedAt: Value(utc(13)),
      userId: const Value(bob),
    ));
    await dev.db.into(dev.db.playlistItems).insert(
          PlaylistItemsCompanion.insert(
            id: 'i2',
            playlistId: 'p1',
            position: 1,
            trackKey: 'lib:b.mp3',
            updatedAt: utc(13),
            deviceId: devA,
            userId: const Value(bob),
          ),
        );
    await dev.service.sync();

    final playlist = rowsOf('playlists', bob).values.single! as Map;
    expect(playlist['id'], isNot('p1'));
    expect(playlist['name'], 'Ours');
    final items = await dev.db.select(dev.db.playlistItems).get();
    expect({for (final i in items) i.id: i.playlistId}, {
      'i1': playlist['id'],
      'i2': playlist['id'],
    });
    final pushedItem = rowsOf('playlist_items', bob).values.single! as Map;
    expect(pushedItem['id'], 'i2');
    expect(pushedItem['playlist_id'], playlist['id']);
    expect(rowsOf('playlist_items', alice).keys, ['i1']);
    expect((rowsOf('playlists', alice)['p1']! as Map)['name'], 'Mine');
  });

  test('the new account\'s own copy of a bookmark or setting replaces the '
      'previous account\'s local one', () async {
    await aliceSyncs();
    // Bob already has the same setting on the server, written earlier.
    remote.seed('settings', {
      ...remoteRow('bob-s', iso(7), {'key': 'theme', 'value': '"dark"'}),
      'user_id': bob,
    });
    await signInAs(bob);
    await dev.service.sync();

    final local = (await dev.db.select(dev.db.settings).get()).single;
    expect((local.id, local.userId, local.value), ('bob-s', bob, '"dark"'));
    expect((rowsOf('settings', alice)['s1']! as Map)['value'], '"sepia"');
    expect((rowsOf('settings', bob)['bob-s']! as Map)['value'], '"dark"');
  });

  test('signing back in to the first account finds its rows as they were',
      () async {
    await aliceSyncs();
    await signInAs(bob);
    await dev.service.sync();

    expect(await signInAs(alice), 0, reason: 'bob left nothing here');
    remote.upserts.clear();
    await dev.service.sync();
    expect(dev.service.currentStatus, SyncStatus.idle);
    expect(rowsOf('bookmarks', alice).keys, ['b1']);
    expect(rowsOf('playlists', alice).keys, ['p1']);
    expect(rowsOf('playlist_items', alice).keys, ['i1']);
    expect((await dev.bookmarks()).map((b) => b.id), ['b1']);
    expect(await dev.db.select(dev.db.playlists).get(), hasLength(1));
  });

  test('a refusal that a new id does not cure fails the sync with a clear '
      'error instead of looping', () async {
    await dev.service.attachAccount(alice);
    await dev.bookmark('b1', 1, 1, at: utc(8), userId: alice);
    remote.refuseAll = true;
    await expectLater(
      dev.service.sync(),
      throwsA(isA<SyncForbiddenException>()),
    );
    expect(dev.service.currentStatus, SyncStatus.error);
    expect('${dev.service.lastError}', contains('refused changes to bookmarks'));
    // Three sends: the batch, the row alone, the row under a new id.
    expect(remote.upserts['bookmarks'], hasLength(3));
  });
}
