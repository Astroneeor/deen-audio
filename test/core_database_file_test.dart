// The real database file: opened through the app's own connection factory
// (background isolate, WAL, exclusive lock) in a temp directory, closed and
// opened again, and refused to a second opener.
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/connection/native_connection.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('deen_audio_db_test');
    file = File(p.join(dir.path, databaseFileName));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase open() => AppDatabase(openDatabaseFile(file));

  Future<Object?> pragma(AppDatabase db, String name) async =>
      (await db.customSelect('PRAGMA $name').getSingle()).data.values.single;

  test('a new file is created in WAL mode with synchronous = NORMAL', () async {
    final db = open();
    addTearDown(db.close);
    expect(await pragma(db, 'journal_mode'), 'wal');
    expect(await pragma(db, 'synchronous'), 1);
    expect(await pragma(db, 'locking_mode'), 'exclusive');
    expect(await pragma(db, 'user_version'), db.schemaVersion);
    expect(file.existsSync(), isTrue);
  });

  test('open, write, close, reopen: everything is still there', () async {
    var db = open();
    final deviceId = await DeviceSettingsRepository(db).deviceId();
    var settings = SettingsRepository(
      db,
      SyncStamper(session: LocalAuthSession(deviceId: deviceId)),
    );
    await settings.write('quran.fontSize', 30);
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            id: 'b1',
            surahNumber: 2,
            ayahNumber: 255,
            updatedAt: DateTime.utc(2026, 12, 1),
            deviceId: deviceId,
          ),
        );
    await db.close();
    expect(file.lengthSync(), greaterThan(0));
    expect(
      File('${file.path}-wal').existsSync(),
      isFalse,
      reason: 'a clean close folds the log back into the file',
    );

    db = open();
    addTearDown(db.close);
    expect(await DeviceSettingsRepository(db).deviceId(), deviceId);
    settings = SettingsRepository(
      db,
      SyncStamper(session: LocalAuthSession(deviceId: deviceId)),
    );
    expect(await settings.read('quran.fontSize'), 30);
    expect((await db.select(db.bookmarks).get()).single.ayahNumber, 255);
    expect(await pragma(db, 'journal_mode'), 'wal');
    expect(await pragma(db, 'integrity_check'), 'ok');
  });

  test('a second opener is refused with a clear error and harms nothing; '
      'it can open once the first has closed', () async {
    final first = open();
    final deviceId = await DeviceSettingsRepository(first).deviceId();

    final second = open();
    Object? error;
    try {
      await DeviceSettingsRepository(second).deviceId();
    } catch (e) {
      error = e;
    }
    await second.close().catchError((Object _) {});
    expect(error, isNotNull, reason: 'the second open must fail');
    expect('$error', contains('Deen Audio is already running'));

    // The first connection is unaffected.
    await DeviceSettingsRepository(first).write('k', 'v');
    expect(await DeviceSettingsRepository(first).read('k'), 'v');
    expect(await pragma(first, 'integrity_check'), 'ok');
    await first.close();

    final third = open();
    addTearDown(third.close);
    expect(await DeviceSettingsRepository(third).deviceId(), deviceId);
    expect(await DeviceSettingsRepository(third).read('k'), 'v');
  });
}
