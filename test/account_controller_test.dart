import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/core/sync/account_gateway.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_service.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/account/providers/account_providers.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_account_gateway.dart';
import 'support/fake_sync_remote.dart';
import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  late FakeSyncRemote remote;
  late FakeAccountGateway gateway;
  late AccountAuthSession session;
  late ProviderContainer container;

  Future<void> configure() async {
    final device = DeviceSettingsRepository(db);
    await device.write(SyncServerConfig.urlKey, 'https://sync.example.test');
    await device.write(SyncServerConfig.anonKeyKey, 'anon');
  }

  Future<ProviderContainer> start() async {
    container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
      authSessionProvider.overrideWithValue(session),
      accountBackendFactoryProvider.overrideWithValue(
          (_) => AccountBackend(gateway: gateway, remote: remote)),
    ]);
    await container.read(accountControllerProvider.notifier).loaded;
    return container;
  }

  AccountState state() => container.read(accountControllerProvider);

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  setUp(() {
    db = testDatabase();
    remote = FakeSyncRemote();
    gateway = FakeAccountGateway();
    session = AccountAuthSession(deviceId: 'dev-a');
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('without a server sync is off and nothing is asked', () async {
    await start();
    expect(state().phase, AccountPhase.noServer);
    expect(session.userId, isNull);
  });

  test('saving a server checks it first', () async {
    await start();
    final ctrl = container.read(accountControllerProvider.notifier);
    await ctrl.saveServer('not a url', 'anon');
    expect(state().phase, AccountPhase.noServer);
    expect(state().error, contains('full address'));

    gateway.serverOk = false;
    await ctrl.saveServer('https://sync.example.test/', 'anon');
    expect(state().phase, AccountPhase.noServer);
    expect(state().error, contains('Could not reach'));

    gateway.serverOk = true;
    await ctrl.saveServer('https://sync.example.test/', 'anon');
    expect(state().phase, AccountPhase.signedOut);
    expect(state().serverUrl, 'https://sync.example.test');
  });

  test('an unencrypted address is refused before the server is contacted',
      () async {
    await start();
    final ctrl = container.read(accountControllerProvider.notifier);
    gateway.serverOk = false; // would say "Could not reach" if it were asked

    await ctrl.saveServer('http://sync.example.test', 'anon');
    expect(state().phase, AccountPhase.noServer);
    expect(state().error, contains('https://'));

    await ctrl.saveServer('http://192.168.1.5:8000', 'anon');
    expect(state().phase, AccountPhase.noServer);
    expect(state().error, contains('own network'));

    gateway.serverOk = true;
    await ctrl.saveServer('http://192.168.1.5:8000', 'anon',
        lanConfirmed: true);
    expect(state().phase, AccountPhase.signedOut);
    expect(state().serverUrl, 'http://192.168.1.5:8000');

    await ctrl.saveServer('http://127.0.0.1:54380', 'anon');
    expect(state().serverUrl, 'http://127.0.0.1:54380');
  });

  test('a saved http address is not used on start unless it was confirmed',
      () async {
    final device = DeviceSettingsRepository(db);
    await device.write(SyncServerConfig.urlKey, 'http://192.168.1.5:8000');
    await device.write(SyncServerConfig.anonKeyKey, 'anon');
    gateway.saved = const AccountUser(id: 'u1', email: 'me@example.test');
    await start();
    expect(state().phase, AccountPhase.noServer);
    expect(state().notice, contains('not encrypted'));
    expect(session.userId, isNull, reason: 'no session was restored');
    container.dispose();

    // Confirmed, but for another address: still not used.
    await device.write(
        SyncServerConfig.lanConfirmedKey, 'http://192.168.1.6:8000');
    await start();
    expect(state().phase, AccountPhase.noServer);
    container.dispose();

    // Confirmed for exactly this address: used.
    await device.write(
        SyncServerConfig.lanConfirmedKey, 'http://192.168.1.5:8000');
    remote = FakeSyncRemote();
    gateway = FakeAccountGateway(
        saved: const AccountUser(id: 'u1', email: 'me@example.test'));
    await start();
    await settle();
    expect(state().phase, AccountPhase.signedIn);
  });

  test('email code sign-in claims local rows and syncs them', () async {
    await configure();
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(
        id: 'b1', surahNumber: 1, ayahNumber: 1,
        updatedAt: DateTime.utc(2026, 12, 1), deviceId: 'dev-a'));
    await start();
    final ctrl = container.read(accountControllerProvider.notifier);
    expect(state().phase, AccountPhase.signedOut);

    await ctrl.sendCode('me@example.test');
    expect(state().phase, AccountPhase.codeSent);
    expect(gateway.sentTo, ['me@example.test']);

    await ctrl.verifyCode('000000');
    expect(state().phase, AccountPhase.codeSent);
    expect(state().error, contains('wrong'));

    await ctrl.verifyCode('123456');
    await settle();
    expect(state().phase, AccountPhase.signedIn);
    expect(state().email, 'me@example.test');
    expect(session.userId, 'user-alice');
    expect(remote.rows('bookmarks')['b1']!['user_id'], 'user-alice');
    expect(state().syncStatus, SyncStatus.idle);
    expect(state().lastSyncedAt, isNotNull);
  });

  test('a saved session signs in at start and syncs', () async {
    await configure();
    gateway.saved = const AccountUser(id: 'user-alice', email: 'a@x.test');
    remote.seed('bookmarks', {
      'id': 'r1', 'user_id': 'user-alice', 'device_id': 'dev-b',
      'updated_at': '2026-12-01T09:00:00.000Z', 'deleted_at': null,
      'surah_number': 2, 'ayah_number': 2,
    });
    await start();
    await settle();
    expect(state().phase, AccountPhase.signedIn);
    expect((await db.select(db.bookmarks).get()).single.id, 'r1');
  });

  test('signing in on a device another account used says that its data '
      'stays here and is not uploaded', () async {
    await configure();
    await DeviceSettingsRepository(db)
        .write('sync.account.userId', 'user-carol');
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(
        id: 'c1', surahNumber: 1, ayahNumber: 1,
        updatedAt: DateTime.utc(2026, 12, 1), deviceId: 'dev-a',
        userId: const Value('user-carol')));
    gateway.saved = const AccountUser(id: 'user-alice', email: 'a@x.test');
    await start();
    await settle();
    expect(state().phase, AccountPhase.signedIn);
    expect(state().notice, contains('another account'));
    expect(state().notice, contains('not uploaded'));
    expect(state().syncStatus, SyncStatus.idle);
    expect(remote.rows('bookmarks'), isEmpty);
    expect((await db.select(db.bookmarks).get()).single.userId, 'user-carol');
  });

  test('sign out keeps local data and stops syncing', () async {
    await configure();
    gateway.saved = const AccountUser(id: 'user-alice', email: 'a@x.test');
    await start();
    await settle();
    await container.read(accountControllerProvider.notifier).signOut();
    expect(state().phase, AccountPhase.signedOut);
    expect(state().syncStatus, SyncStatus.disabled);
    expect(session.userId, isNull);
  });

  test('delete account detaches local rows and says so', () async {
    await configure();
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(
        id: 'b1', surahNumber: 1, ayahNumber: 1,
        updatedAt: DateTime.utc(2026, 12, 1), deviceId: 'dev-a',
        userId: const Value('user-alice')));
    gateway.saved = const AccountUser(id: 'user-alice', email: 'a@x.test');
    await start();
    await settle();
    await container.read(accountControllerProvider.notifier).deleteAccount();
    expect(gateway.deleted, isTrue);
    expect(state().phase, AccountPhase.signedOut);
    expect(state().notice, contains('deleted'));
    expect((await db.select(db.bookmarks).get()).single.userId, isNull);
  });

  test('a session ended by the server signs out with a notice', () async {
    await configure();
    gateway.saved = const AccountUser(id: 'user-alice', email: 'a@x.test');
    await start();
    await settle();
    gateway.expire();
    await settle();
    expect(state().phase, AccountPhase.signedOut);
    expect(state().notice, contains('session ended'));
  });
}
