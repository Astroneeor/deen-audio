// Schema upgrades on a real file with user data: a v1 and a v2 database are
// written to a temp directory from the DDL fixtures with rows in EVERY
// table, opened through the app's own connection factory, and compared row
// for row. Also: an upgrade that fails part-way changes nothing.
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/quran_search_index.dart';
import 'package:deen_audio/core/database/connection/native_connection.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'support/test_database.dart';

/// One or more rows for every table of the v1 schema (v2 has the same
/// tables plus the search index), shaped like a used install.
const _rows = [
  "INSERT INTO surahs VALUES (1, 'الفاتحة', 'Al-Faatiha', 'The Opening', 7, "
      "'Meccan'), (2, 'البقرة', 'Al-Baqara', 'The Cow', 286, 'Medinan')",
  "INSERT INTO ayahs VALUES (1, 1, 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', "
      "'In the name of Allah'), (2, 255, 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ', "
      "'Allah - there is no deity except Him'), (2, 256, 'لَا إِكْرَاهَ', NULL)",
  "INSERT INTO bookmarks VALUES ('b1', 1700000000000, NULL, 'dev-1', NULL, 2, "
      "255), ('b2', 1700000001000, 1700000002000, 'dev-1', 'user-1', 1, 1)",
  "INSERT INTO settings VALUES ('s1', 1700000000000, NULL, 'dev-1', NULL, "
      "'quran.fontSize', '30'), ('s2', 1700000000001, NULL, 'dev-1', NULL, "
      "'theme', '\"sepia\"')",
  "INSERT INTO playlists VALUES ('p1', 1700000000000, NULL, 'dev-1', NULL, "
      "'Morning', 1690000000000)",
  "INSERT INTO playlist_items VALUES "
      "('i1', 1700000000000, NULL, 'dev-1', NULL, 'p1', 0, 'lib:Quran/001.mp3'),"
      "('i2', 1700000000000, NULL, 'dev-1', NULL, 'p1', 1, 'dl:reciter-002'),"
      "('i3', 1700000000500, 1700000000500, 'dev-1', NULL, 'p1', 1, 'lib:x.mp3')",
  "INSERT INTO track_states VALUES ('t1', 1700000000000, NULL, 'dev-1', NULL, "
      "'lib:Quran/001.mp3', 1, 1699999999000), ('t2', 1700000000000, NULL, "
      "'dev-1', NULL, 'dl:reciter-002', 0, NULL)",
  "INSERT INTO reading_sessions VALUES ('r1', 1700000000000, NULL, 'dev-1', "
      "NULL, 1699999000000, 1699999600000, 2, 1, 25)",
  "INSERT INTO tracks (title, artist, type, file_path, duration_ms, "
      "surah_number, track_key, source) VALUES ('001', 'Reciter', 'quran', "
      "'/home/u/HalalAudio/Quran/001.mp3', 48000, '1', 'lib:Quran/001.mp3', "
      "'scanned')",
  "INSERT INTO download_items VALUES ('reciter-002', 'reciter', "
      "'https://example.com/002.mp3', 'audio/reciter/002.mp3', 5000000, "
      "1234567, 'paused', NULL, 'abc123'), ('reciter-003', 'reciter', "
      "'https://example.com/003.mp3', 'audio/reciter/003.mp3', NULL, 0, "
      "'failed', 'Connection lost', NULL)",
  "INSERT INTO device_settings VALUES ('device.id', 'dev-1'), "
      "('playback.position', '61000')",
];

/// Writes a database of schema [version] (1 or 2) to [file], with [_rows].
void _writeOldInstall(File file, int version, {String? extraSql}) {
  final ddl = File('test/fixtures/schema_v$version.sql').readAsStringSync();
  final raw = sqlite.sqlite3.open(file.path);
  try {
    // One commit, no fsync: the fixture is not what is being tested, and
    // this keeps the test quick on a slow or busy disk.
    raw.execute('PRAGMA synchronous = OFF');
    raw.execute('BEGIN');
    for (final stmt in ddl.split(';\n').where((s) => s.trim().isNotEmpty)) {
      raw.execute(stmt);
    }
    _rows.forEach(raw.execute);
    if (version >= 2) {
      raw.execute(
        "INSERT INTO ayah_search (rowid, arabic, translation) VALUES "
        "(1001, 'بسم الله الرحمن الرحيم', 'In the name of Allah'), "
        "(2255, 'الله لا اله الا هو', 'Allah - there is no deity except Him'), "
        "(2256, 'لا اكراه', '')",
      );
    }
    if (extraSql != null) raw.execute(extraSql);
    raw.execute('COMMIT');
    raw.userVersion = version;
  } finally {
    raw.close();
  }
}

/// Every ordinary table (no FTS index or its shadow tables) → its rows.
Map<String, List<Map<String, Object?>>> _dump(sqlite.Database raw) {
  final tables = raw
      .select(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' AND name NOT LIKE '%_search%' "
        "ORDER BY name",
      )
      .map((r) => r['name'] as String);
  return {
    for (final t in tables)
      t: [
        // Ordered by the primary key (or the first column).
        for (final row in raw.select(
          'SELECT * FROM "$t" ORDER BY ${_order(raw, t)}',
        ))
          Map.of(row),
      ],
  };
}

String _order(sqlite.Database raw, String table) {
  final key = [
    for (final c in raw.select('PRAGMA table_info("$table")'))
      if (c['pk'] != 0) '"${c['name']}"',
  ];
  return key.isEmpty ? '1' : key.join(', ');
}

Map<String, List<Map<String, Object?>>> _dumpFile(File file) {
  final raw = sqlite.sqlite3.open(file.path);
  try {
    return _dump(raw);
  } finally {
    raw.close();
  }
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
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('deen_audio_migration_test');
    file = File(p.join(dir.path, databaseFileName));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  for (final from in [1, 2]) {
    test('v$from → v3 on disk keeps every row of every table', () async {
      _writeOldInstall(file, from);
      final before = _dumpFile(file);
      expect(before.keys, hasLength(11));
      for (final entry in before.entries) {
        expect(entry.value, isNotEmpty, reason: '${entry.key} has no rows');
      }

      var db = AppDatabase(openDatabaseFile(file));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 3);
      final fresh = testDatabase();
      addTearDown(fresh.close);
      // The Quran index covers the ayahs that were there (built by the
      // v1 → v2 step, kept by v2 → v3).
      final hits = await db.searchAyahs('translation : "deity"*', 5).get();
      expect(hits.single.ayahNumber, 255);
      expect(await db.searchAyahs('arabic : "اكراه"*', 5).get(), hasLength(1));
      // The data is readable through the typed API too.
      final items =
          await (db.select(db.playlistItems)
                ..where((t) => t.playlistId.equals('p1') & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.asc(t.position)]))
              .get();
      expect(items.map((i) => i.trackKey), [
        'lib:Quran/001.mp3',
        'dl:reciter-002',
      ]);
      final paused = await (db.select(
        db.downloadItems,
      )..where((t) => t.fileId.equals('reciter-002'))).getSingle();
      expect((paused.status, paused.bytesDone), ('paused', 1234567));
      final favourite = await (db.select(
        db.trackStates,
      )..where((t) => t.id.equals('t1'))).getSingle();
      expect(favourite.isFavorite, isTrue);
      expect(
        favourite.lastPlayed,
        DateTime.fromMillisecondsSinceEpoch(1699999999000, isUtc: true),
      );
      await db.close();

      final after = _dumpFile(file);
      // The one row an upgrade may add: v1 → v2 builds the search index and
      // records its format.
      final marker = after['device_settings']!
          .where((r) => r['key'] == ayahSearchFormatKey)
          .toList();
      expect(marker.map((r) => r['value']), from < 2 ? [ayahSearchFormat] : []);
      after['device_settings']!.removeWhere(marker.contains);
      for (final entry in before.entries) {
        expect(after[entry.key], entry.value, reason: entry.key);
      }
      for (final added in after.keys.where((k) => !before.containsKey(k))) {
        expect(after[added], isEmpty, reason: '$added starts empty');
      }

      // A second launch opens the upgraded file without migrating again.
      db = AppDatabase(openDatabaseFile(file));
      addTearDown(db.close);
      expect(await db.select(db.bookmarks).get(), hasLength(2));
      final check = await db.customSelect('PRAGMA integrity_check').getSingle();
      expect(check.data.values.single, 'ok');
      // A v2 install keeps its format 1 search index (prefix indexes)
      // through the upgrade; the first Quran init converts it. After that
      // the schema is the one of a fresh install.
      await rebuildAyahSearchIndex(db);
      expect(await _schema(db), await _schema(fresh));
    });
  }

  test('an upgrade that fails part-way changes nothing (schema, version and '
      'rows are as before), and succeeds once the cause is gone', () async {
    // A stray table without the indexed columns makes the last v3 step (the
    // indexes) fail, after the v2 step and the new tables already ran.
    _writeOldInstall(file, 1, extraSql: 'CREATE TABLE hadiths (stray INTEGER)');
    final before = _dumpFile(file);

    final broken = AppDatabase(openDatabaseFile(file));
    await expectLater(
      broken.select(broken.bookmarks).get(),
      throwsA(predicate((e) => '$e'.contains('collection_id'))),
    );
    await broken.close();

    final raw = sqlite.sqlite3.open(file.path);
    expect(raw.userVersion, 1, reason: 'the version did not move');
    expect(
      _dump(raw),
      before,
      reason: 'no new table, no lost row: the upgrade was rolled back whole',
    );
    expect(
      raw.select("SELECT name FROM sqlite_master WHERE name = 'ayah_search'"),
      isEmpty,
      reason: 'the v2 step was rolled back with the rest',
    );
    raw.execute('DROP TABLE hadiths');
    raw.close();

    // The next start runs the whole upgrade again.
    final db = AppDatabase(openDatabaseFile(file));
    addTearDown(db.close);
    expect(await db.select(db.bookmarks).get(), hasLength(2));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
    final fresh = testDatabase();
    addTearDown(fresh.close);
    expect(await _schema(db), await _schema(fresh));
    expect(await db.searchAyahs('arabic : "اكراه"*', 5).get(), hasLength(1));
  });
}
