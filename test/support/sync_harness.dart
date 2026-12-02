import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/local_sync_store.dart';
import 'package:deen_audio/core/sync/supabase_sync_service.dart';
import 'package:deen_audio/core/sync/sync_cursors.dart';
import 'package:deen_audio/core/sync/sync_registry.dart';
import 'package:deen_audio/core/sync/sync_remote.dart';
import 'package:drift/drift.dart';

import 'fake_sync_remote.dart';
import 'test_database.dart';

const alice = 'user-alice';
const devA = 'dev-a';
const devB = 'dev-b';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2026, 12, 1, h, m);
String iso(int h, [int m = 0]) => utc(h, m).toIso8601String();

/// One device: its own database, cursors, session and sync service, all
/// talking to a shared [FakeSyncRemote].
class SyncDevice {
  SyncDevice(this.remote, {String deviceId = devA, String? userId = alice})
      : db = testDatabase() {
    session = AccountAuthSession(deviceId: deviceId, userId: userId);
    cursors = SyncCursors(DeviceSettingsRepository(db));
    service = newService();
  }

  final FakeSyncRemote remote;
  final AppDatabase db;
  late final AccountAuthSession session;
  late final SyncCursors cursors;
  late SupabaseSyncService service;
  DateTime clock = utc(12);
  int pullPageSize = 500;

  /// A fresh service over the same database (as after an app restart).
  SupabaseSyncService newService({SyncRemote? remote}) => SupabaseSyncService(
        store: LocalSyncStore(db),
        remote: remote ?? this.remote,
        tables: syncTables(db),
        cursors: cursors,
        session: session,
        now: () => clock,
        pullPageSize: pullPageSize,
      );

  Future<void> bookmark(String id, int surah, int ayah,
          {DateTime? at, DateTime? deletedAt, String? userId}) =>
      db.into(db.bookmarks).insertOnConflictUpdate(BookmarksCompanion.insert(
            id: id,
            surahNumber: surah,
            ayahNumber: ayah,
            updatedAt: at ?? clock,
            deletedAt: Value(deletedAt),
            deviceId: session.deviceId,
            userId: Value(userId),
          ));

  Future<void> setting(String id, String key, String value, {DateTime? at}) =>
      db.into(db.settings).insertOnConflictUpdate(SettingsCompanion.insert(
            id: id,
            key: key,
            value: value,
            updatedAt: at ?? clock,
            deviceId: session.deviceId,
          ));

  Future<List<BookmarkRow>> bookmarks() => db.select(db.bookmarks).get();

  Future<void> close() => db.close();
}

/// A server row as another device (devB) would have pushed it.
Map<String, Object?> remoteRow(String id, String updatedAt,
        Map<String, Object?> fields,
        {String device = devB, String? deletedAt}) =>
    {
      'id': id,
      'user_id': alice,
      'device_id': device,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
      ...fields,
    };
