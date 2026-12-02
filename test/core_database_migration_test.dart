// Schema migration v1 → v2 (adds the ayah_search FTS5 index), and on to the
// current version (v2 → v3 is tested from its own fixture in
// core_database_migration_v3_test.dart).
//
// drift_dev's schema tooling (`schema dump` / SchemaVerifier) does not build
// against drift 2.34.1 with the newest drift_dev Flutter 3.41 resolves
// (2.34.0), so this test plays its part: test/fixtures/schema_v1.sql is the
// exact DDL the v1 AppDatabase created (dumped from sqlite_master before the
// bump). A v1 database is built from it, filled like an existing install,
// opened with the current AppDatabase, and checked against a fresh install.
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/quran/data/quran_json_parser.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/data/quran_search_repository.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'support/test_database.dart';

/// A v1 database holding the full Quran and one bookmark, as an install
/// that ran the v1 app would.
AppDatabase _openV1Install() {
  final data = QuranJsonParser.parse(
    File('assets/quran/quran_simple.json').readAsStringSync(),
    File('assets/quran/translation_en.json').readAsStringSync(),
  );
  final ddl = File('test/fixtures/schema_v1.sql').readAsStringSync();
  return AppDatabase(
    NativeDatabase.memory(
      setup: (sqlite.Database raw) {
        if (raw.userVersion != 0) return;
        for (final stmt in ddl.split(';\n').where((s) => s.trim().isNotEmpty)) {
          raw.execute(stmt);
        }
        raw.execute('BEGIN');
        final surah = raw.prepare(
          'INSERT INTO surahs VALUES (?, ?, ?, ?, ?, ?)',
        );
        for (final s in data.surahs) {
          surah.execute([
            s.number,
            s.name,
            s.englishName,
            s.englishNameTranslation,
            s.numberOfAyahs,
            s.revelationType,
          ]);
        }
        final ayah = raw.prepare('INSERT INTO ayahs VALUES (?, ?, ?, ?)');
        for (final a in data.ayahs) {
          ayah.execute([
            a.surahNumber,
            a.ayahNumber,
            a.arabicText,
            a.translation,
          ]);
        }
        raw.execute(
          "INSERT INTO device_settings VALUES "
          "('quran.dataVersion', '${QuranRepository.dataVersion}')",
        );
        raw.execute(
          "INSERT INTO bookmarks (id, updated_at, device_id, "
          "surah_number, ayah_number) VALUES ('b1', 0, 'device-1', 2, 255)",
        );
        raw.execute('COMMIT');
        surah.close();
        ayah.close();
        raw.userVersion = 1;
      },
    ),
  );
}

Future<Map<String, String>> _schema(AppDatabase db) async {
  final rows = await db
      .customSelect(
        "SELECT name, sql FROM sqlite_master "
        "WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'",
      )
      .get();
  return {for (final r in rows) r.read<String>('name'): r.read<String>('sql')};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'the v1 fixture is the v1 schema: every v2 table but the index',
    () async {
      final v2 = File('test/fixtures/schema_v2.sql').readAsStringSync();
      final ddl = File('test/fixtures/schema_v1.sql').readAsStringSync();
      for (final stmt in v2.split(';\n').where((s) => s.trim().isNotEmpty)) {
        if (stmt.contains('ayah_search')) continue;
        expect(ddl, contains(stmt), reason: stmt);
      }
    },
  );

  test('upgrading v1 creates and fills the search index', () async {
    final db = _openV1Install();
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
    expect((await db.select(db.ayahSearch).get()).length, 6236);

    final hits = await QuranSearchRepository(
      db,
    ).search(QuranSearchQuery.parse('الرحمن الرحيم'));
    expect(
      hits.hits.map((h) => '${h.surahNumber}:${h.ayahNumber}'),
      contains('1:1'),
    );
  });

  test('after the upgrade the schema equals a fresh install', () async {
    final upgraded = _openV1Install();
    final fresh = testDatabase();
    addTearDown(upgraded.close);
    addTearDown(fresh.close);
    expect(await _schema(upgraded), await _schema(fresh));
  });

  test('the upgrade keeps user data and needs no re-seed', () async {
    final db = _openV1Install();
    addTearDown(db.close);
    final bookmarks = await db.select(db.bookmarks).get();
    expect(bookmarks.single.surahNumber, 2);
    expect(bookmarks.single.ayahNumber, 255);

    final stamper = SyncStamper(
      session: const LocalAuthSession(deviceId: 'device-1'),
    );
    final repo = QuranRepository(
      db,
      stamper,
      SettingsRepository(db, stamper),
      DeviceSettingsRepository(db),
    );
    expect(await repo.isSeeded(), isTrue);
  });

  test('a fresh install starts with an empty index', () async {
    final db = testDatabase();
    addTearDown(db.close);
    expect(await db.select(db.ayahSearch).get(), isEmpty);
  });
}
