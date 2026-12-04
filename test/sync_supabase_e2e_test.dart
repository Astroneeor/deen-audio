// End-to-end check of sign-in and sync against a real self-hosted Supabase
// (server/docker-compose.yml with a Mailpit SMTP catcher). Skipped unless
// DEEN_SYNC_E2E_URL is set; see server/README.md, "Testing the stack".
//
//   DEEN_SYNC_E2E_URL=http://127.0.0.1:54380 DEEN_SYNC_E2E_ANON=<anon key> \
//   DEEN_SYNC_E2E_MAILPIT=http://127.0.0.1:54381 \
//   flutter test test/sync_supabase_e2e_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/sync/account_gateway.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/local_sync_store.dart';
import 'package:deen_audio/core/sync/supabase/supabase_account_gateway.dart';
import 'package:deen_audio/core/sync/supabase_sync_service.dart';
import 'package:deen_audio/core/sync/sync_cursors.dart';
import 'package:deen_audio/core/sync/sync_registry.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import 'support/test_database.dart';

final _env = Platform.environment;
final _url = _env['DEEN_SYNC_E2E_URL'];
final _anon = _env['DEEN_SYNC_E2E_ANON'] ?? '';
final _mailpit = _env['DEEN_SYNC_E2E_MAILPIT'] ?? '';
const _uuid = Uuid();

class _Device {
  _Device() : db = testDatabase() {
    device = DeviceSettingsRepository(db);
    session = AccountAuthSession(deviceId: _uuid.v4());
    backend = supabaseBackend(_url!, _anon, device);
  }
  final AppDatabase db;
  late final DeviceSettingsRepository device;
  late final AccountAuthSession session;
  late final AccountBackend backend;

  SupabaseSyncService service({int page = 500}) => SupabaseSyncService(
        store: LocalSyncStore(db),
        remote: backend.remote,
        tables: syncTables(db),
        cursors: SyncCursors(device),
        session: session,
        pullPageSize: page,
      );

  Future<void> bookmark(String id, int s, int a, {DateTime? deleted}) =>
      db.into(db.bookmarks).insertOnConflictUpdate(BookmarksCompanion.insert(
          id: id, surahNumber: s, ayahNumber: a,
          updatedAt: DateTime.now().toUtc(), deletedAt: Value(deleted),
          deviceId: session.deviceId));

  Future<void> setting(String id, String key, String value, DateTime at) =>
      db.into(db.settings).insertOnConflictUpdate(SettingsCompanion.insert(
          id: id, key: key, value: value, updatedAt: at,
          deviceId: session.deviceId));
}

Future<String> _latestCode(String email) async {
  for (var i = 0; i < 20; i++) {
    final res = await http.get(Uri.parse(
        '$_mailpit/api/v1/search?query=${Uri.encodeQueryComponent('to:$email')}'));
    final msgs = (jsonDecode(res.body)['messages'] as List);
    if (msgs.isNotEmpty) {
      final id = msgs.first['ID'];
      final msg = await http.get(Uri.parse('$_mailpit/api/v1/message/$id'));
      final text = jsonDecode(msg.body)['Text'] as String;
      return RegExp(r'\b(\d{6,10})\b').firstMatch(text)!.group(1)!;
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
  throw StateError('no code email for $email');
}

void main() {
  test('sign in by email code, sync two devices, delete account', () async {
    final a = _Device(), b = _Device();
    final email = 'e2e-${_uuid.v4().substring(0, 8)}@example.test';

    await a.backend.gateway.checkServer();
    await a.backend.gateway.sendCode(email);
    final user = await a.backend.gateway.verifyCode(email, await _latestCode(email));
    expect(user.email, email);
    a.session.userId = user.id;

    // Device B signs in with the same account (restored session).
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final saved = await a.device.read(SupabaseAccountGateway.sessionKey);
    expect(saved, isNotNull, reason: 'session kept in device_settings');
    await b.device.write(SupabaseAccountGateway.sessionKey, saved!);
    expect((await b.backend.gateway.restore())!.id, user.id);
    b.session.userId = user.id;

    // A: data made before sign-in is claimed and pushed.
    for (var i = 1; i <= 5; i++) {
      await a.bookmark(_uuid.v4(), 1, i);
    }
    final fontId = _uuid.v4();
    await a.setting(fontId, 'quran.fontSize', '28',
        DateTime.utc(2026, 12, 1, 10));
    await a.setting(_uuid.v4(), 'prayer.location', '{"lat":1}',
        DateTime.utc(2026, 12, 1, 10));
    final sa = a.service();
    await sa.attachAccount(user.id);
    await sa.sync();

    // B pulls in pages of 2 (keyset paging through PostgREST filters).
    final sb = b.service(page: 2);
    await sb.attachAccount(user.id);
    await sb.sync();
    expect((await b.db.select(b.db.bookmarks).get()).length, 5);
    final bSettings = await b.db.select(b.db.settings).get();
    expect(bSettings.map((s) => s.key), ['quran.fontSize'],
        reason: 'prayer location stays on device A');

    // Conflict: B's newer edit wins over A's older one.
    await b.setting(fontId, 'quran.fontSize', '34', DateTime.utc(2026, 12, 1, 12));
    await a.setting(fontId, 'quran.fontSize', '20', DateTime.utc(2026, 12, 1, 11));
    await sb.sync();
    await sa.sync();
    final aFont = await (a.db.select(a.db.settings)
          ..where((t) => t.id.equals(fontId)))
        .getSingle();
    expect(aFont.value, '34');

    // Same bookmark made on both devices: converges on one row.
    await a.bookmark(_uuid.v4(), 3, 3);
    await b.bookmark(_uuid.v4(), 3, 3);
    await sa.sync();
    await sb.sync();
    await sa.sync();
    Future<List<String>> ids(_Device d) async => [
          for (final r in await (d.db.select(d.db.bookmarks)
                ..where((t) => t.surahNumber.equals(3)))
              .get())
            r.id
        ];
    expect(await ids(a), hasLength(1));
    expect(await ids(a), await ids(b));

    // Tombstone travels.
    final gone = (await ids(a)).single;
    await a.bookmark(gone, 3, 3, deleted: DateTime.now().toUtc());
    await sa.sync();
    await sb.sync();
    final bGone = await (b.db.select(b.db.bookmarks)
          ..where((t) => t.id.equals(gone)))
        .getSingle();
    expect(bGone.deletedAt, isNotNull);

    // Account deletion removes the server data.
    await a.backend.gateway.deleteAccount();
    await sa.detachAccount();
    expect(a.backend.gateway.currentUser, isNull);

    await a.db.close();
    await b.db.close();
  }, skip: _url == null ? 'set DEEN_SYNC_E2E_URL to run' : false,
      timeout: const Timeout(Duration(minutes: 2)));
}
