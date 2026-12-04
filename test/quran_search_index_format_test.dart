// The Quran search index format (2: no prefix indexes): fresh installs get
// it, installs that still hold format 1 are converted once without a schema
// version bump, and the database file really gets smaller.
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/connection/native_connection.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/database/quran_search_index.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/data/quran_search_repository.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'support/test_database.dart';

/// The table as app versions up to 0.1.0 created it (format 1).
const _format1 =
    "CREATE VIRTUAL TABLE ayah_search USING fts5(arabic, translation, "
    "tokenize = 'unicode61 remove_diacritics 2', prefix = '2 3')";

QuranRepository _repo(AppDatabase db) {
  final stamper = SyncStamper(
    session: const LocalAuthSession(deviceId: 'device-1'),
  );
  return QuranRepository(
    db,
    stamper,
    SettingsRepository(db, stamper),
    DeviceSettingsRepository(db),
  );
}

/// Turns a seeded database back into what a 0.1.0 install holds: the
/// format-1 table, filled, and no format record.
Future<void> _downgradeToFormat1(AppDatabase db) async {
  await db.customStatement('DROP TABLE ayah_search');
  await db.customStatement(_format1);
  await db.customStatement(
    'INSERT INTO ayah_search (rowid, arabic, translation) '
    'SELECT rowid, arabic, translation FROM ayah_search_copy',
  );
  await db.customStatement('DROP TABLE ayah_search_copy');
  await DeviceSettingsRepository(db).remove(ayahSearchFormatKey);
}

Future<void> _keepIndexCopy(AppDatabase db) => db.customStatement(
  'CREATE TABLE ayah_search_copy AS '
  'SELECT rowid, arabic, translation FROM ayah_search',
);

Future<String> _indexSql(AppDatabase db) async =>
    (await db
            .customSelect(
              "SELECT sql FROM sqlite_master WHERE name = 'ayah_search'",
            )
            .getSingle())
        .read<String>('sql');

Future<int> _indexRows(AppDatabase db) async =>
    (await db.customSelect('SELECT COUNT(*) AS n FROM ayah_search').getSingle())
        .read<int>('n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a fresh install is seeded in the current format', () async {
    final db = testDatabase();
    addTearDown(db.close);
    await _repo(db).seed();
    expect(await _indexSql(db), isNot(contains('prefix')));
    expect(
      await DeviceSettingsRepository(db).read(ayahSearchFormatKey),
      ayahSearchFormat,
    );
    expect(await _repo(db).isSeeded(), isTrue);
  });

  test('a format 1 install is converted once: same rows, same answers, '
      'prefix search still works', () async {
    final db = testDatabase();
    addTearDown(db.close);
    final repo = _repo(db);
    await repo.seed();
    final search = QuranSearchRepository(db);
    Future<List<String>> find(String q) async => [
      for (final h in (await search.search(QuranSearchQuery.parse(q))).hits)
        '${h.surahNumber}:${h.ayahNumber}',
    ];
    const queries = ['Kursi', 'pa', 'pat', 'Lord worlds', 'ال', 'رحم', 'الله'];
    await _keepIndexCopy(db);
    await _downgradeToFormat1(db);
    expect(await _indexSql(db), contains("prefix = '2 3'"));
    expect(await repo.isSeeded(), isTrue, reason: 'still a usable install');
    final before = {for (final q in queries) q: await find(q)};
    expect(before['pa'], isNotEmpty);
    expect(before['ال'], isNotEmpty);

    await repo.upgradeSearchIndex();

    expect(await _indexSql(db), isNot(contains('prefix')));
    expect(await _indexRows(db), QuranRepository.expectedAyahCount);
    expect(
      await DeviceSettingsRepository(db).read(ayahSearchFormatKey),
      ayahSearchFormat,
    );
    expect({for (final q in queries) q: await find(q)}, before);
    final fresh = testDatabase();
    addTearDown(fresh.close);
    expect(await _indexSql(db), await _indexSql(fresh));

    // Current already: the next launch does not rebuild.
    await db.customStatement('DELETE FROM ayah_search WHERE rowid = 1001');
    await repo.upgradeSearchIndex();
    expect(await _indexRows(db), QuranRepository.expectedAyahCount - 1);
  });

  test(
    'on disk the converted database file is at least 1.5 MB smaller',
    () async {
      final dir = Directory.systemTemp.createTempSync('deen_audio_index_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, databaseFileName));

      var db = AppDatabase(openDatabaseFile(file));
      await _repo(db).seed();
      await _keepIndexCopy(db);
      await _downgradeToFormat1(db);
      await db.customStatement('VACUUM');
      await db.close();
      final format1 = file.lengthSync();

      db = AppDatabase(openDatabaseFile(file));
      await _repo(db).upgradeSearchIndex();
      expect(await _indexRows(db), QuranRepository.expectedAyahCount);
      await db.close();
      final format2 = file.lengthSync();

      expect(format1 - format2, greaterThan(1536 * 1024));
      printOnFailure('format 1: $format1 bytes, format 2: $format2 bytes');
    },
  );
}
