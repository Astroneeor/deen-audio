// Schema migration v2 → v3 (content packs, hadith search, hadith bookmarks).
//
// As in core_database_migration_test.dart: test/fixtures/schema_v2.sql is
// the exact DDL the v2 AppDatabase created (dumped from sqlite_master before
// the bump, FTS5 shadow tables left out because the virtual table creates
// them). A v2 database is built from it, filled like an existing install,
// opened with the current AppDatabase, and checked against a fresh install.
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/quran_search_index.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'support/test_database.dart';

const _v3Tables = [
  'content_packs',
  'hadith_collections',
  'hadith_categories',
  'hadiths',
  'hadith_category_links',
  'quran_translations',
  'tafsir_entries',
  'word_translations',
  'quran_words',
  'hadith_bookmarks',
];

List<String> _statements(String ddl) =>
    ddl.split(';\n').where((s) => s.trim().isNotEmpty).toList();

/// A v2 install: one surah with its search index, a bookmark, a setting and
/// a reading session.
AppDatabase _openV2Install() {
  final ddl = File('test/fixtures/schema_v2.sql').readAsStringSync();
  return AppDatabase(
    NativeDatabase.memory(
      setup: (sqlite.Database raw) {
        if (raw.userVersion != 0) return;
        for (final stmt in _statements(ddl)) {
          raw.execute(stmt);
        }
        raw.execute(
          "INSERT INTO surahs VALUES (1, 'الفاتحة', 'Al-Faatiha', "
          "'The Opening', 7, 'Meccan')",
        );
        raw.execute(
          "INSERT INTO ayahs VALUES (1, 1, 'بِسْمِ اللَّهِ', 'In the name')",
        );
        raw.execute(
          "INSERT INTO ayah_search (rowid, arabic, translation) "
          "VALUES (1001, 'بسم الله', 'In the name')",
        );
        raw.execute(
          "INSERT INTO bookmarks (id, updated_at, device_id, surah_number, "
          "ayah_number) VALUES ('b1', 0, 'device-1', 1, 1)",
        );
        raw.execute(
          "INSERT INTO settings (id, updated_at, device_id, key, value) "
          "VALUES ('s1', 0, 'device-1', 'quran.fontSize', '30')",
        );
        raw.execute(
          "INSERT INTO reading_sessions (id, updated_at, device_id, "
          "started_at, surah_number, from_ayah, to_ayah) "
          "VALUES ('r1', 0, 'device-1', 0, 1, 1, 7)",
        );
        raw.userVersion = 2;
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

  test('the v2 fixture is a fresh install minus the v3 additions', () async {
    final fresh = testDatabase();
    addTearDown(fresh.close);
    final ddl = File('test/fixtures/schema_v2.sql').readAsStringSync();
    final v3 = await _schema(fresh);
    for (final entry in v3.entries) {
      final added =
          _v3Tables.any(entry.value.contains) ||
          entry.key.startsWith('hadith_search') ||
          entry.key.startsWith('ayah_search_');
      if (added) continue;
      // The v2 fixture has the search index as 0.1.0 made it (format 1).
      final sql = entry.key == 'ayah_search'
          ? entry.value.replaceFirst("2')", "2', prefix = '2 3')")
          : entry.value;
      expect(ddl, contains(sql), reason: entry.key);
    }
  });

  test('upgrading v2 → v3 creates the new tables, empty', () async {
    final db = _openV2Install();
    addTearDown(db.close);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
    for (final table in [..._v3Tables, 'hadith_search']) {
      final n = await db
          .customSelect('SELECT COUNT(*) AS n FROM $table')
          .getSingle();
      expect(n.read<int>('n'), 0, reason: table);
    }
  });

  test('after the upgrade the schema equals a fresh v3 install', () async {
    final upgraded = _openV2Install();
    final fresh = testDatabase();
    addTearDown(upgraded.close);
    addTearDown(fresh.close);
    // A v2 install keeps its format 1 search index (prefix indexes) through
    // the upgrade; the first Quran init converts it (ayahSearchFormat).
    final before = await _schema(upgraded);
    expect(before['ayah_search'], contains("prefix = '2 3'"));
    expect(
      {...before}..remove('ayah_search'),
      {...await _schema(fresh)}..remove('ayah_search'),
    );
    await rebuildAyahSearchIndex(upgraded);
    expect(await _schema(upgraded), await _schema(fresh));
  });

  test('the upgrade keeps user data and the Quran index', () async {
    final db = _openV2Install();
    addTearDown(db.close);
    expect((await db.select(db.bookmarks).get()).single.id, 'b1');
    expect((await db.select(db.settings).get()).single.value, '30');
    expect((await db.select(db.readingSessions).get()).single.toAyah, 7);
    final hits = await db.searchAyahs('arabic : "بسم"*', 5).get();
    expect(hits.single.ayahNumber, 1);
  });

  test('the new tables work after the upgrade', () async {
    final db = _openV2Install();
    addTearDown(db.close);
    await db
        .into(db.hadithCollections)
        .insert(
          HadithCollectionsCompanion.insert(
            id: 'c',
            title: 'C',
            language: 'en',
          ),
        );
    final id = await db
        .into(db.hadiths)
        .insert(
          HadithsCompanion.insert(
            collectionId: 'c',
            hadithKey: 'c:1',
            number: '1',
            sortOrder: 1,
            textEnglish: const Value('Actions are by intentions'),
          ),
        );
    await db
        .into(db.hadithSearch)
        .insert(
          HadithSearchCompanion.insert(
            rowid: Value(id),
            arabic: '',
            english: 'Actions are by intentions',
          ),
        );
    final hits = await db.searchHadiths('english : "intent"*', 5).get();
    expect(hits.single.hadithKey, 'c:1');
  });
}
