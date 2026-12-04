// Content pack imports that fail part-way: the HadeethEnc category fetch
// resumes, nothing half-imported is recorded as installed, and an update
// only replaces the installed file after its import succeeded.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/content_pack_installer.dart';
import 'package:deen_audio/features/downloads/data/content_pack_store.dart';
import 'package:deen_audio/features/downloads/data/content_updates.dart';
import 'package:deen_audio/features/downloads/data/download_service.dart';
import 'package:deen_audio/features/hadith/data/hadeethenc_categories.dart';
import 'package:deen_audio/features/hadith/data/hadith_importer.dart';
import 'package:deen_audio/features/hadith/data/hadith_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/memory_file_store.dart';
import 'support/test_database.dart';

final _csv = File('test/fixtures/hadeethenc_sample.csv').readAsStringSync();
final _newCsv = _csv.replaceAll('v1.25.0', 'v1.26.0');

final _henc = CatalogPack(
  id: 'hadeethenc-en',
  kind: PackKind.hadithCollection,
  title: 'HadeethEnc',
  sourceName: 'HadeethEnc.com',
  sourceUrl: 'https://hadeethenc.com/en',
  version: '1.25.0',
  attribution: 'HadeethEnc.com',
  language: 'en',
  format: PackFormat.hadeethencCsv,
  updateCheckUrl: 'https://hadeethenc.com/en/check/en/v{version}',
  updateUrlTemplate:
      'https://hadeethenc.com/downloads/csv/HadeethEnc.com_en-v{version}.csv',
  files: [
    CatalogFile(
      id: 'hadeethenc-en-csv',
      title: 'CSV',
      url: Uri.parse('https://hadeethenc.com/downloads/csv/x.csv'),
      fileName: 'HadeethEnc.com_en-v1.25.0.csv',
    ),
  ],
);

/// A store whose `markInstalled` fails while [broken] is set.
class _BrokenStore extends ContentPackStore {
  _BrokenStore(super.db);
  bool broken = false;

  @override
  Future<void> markInstalled({
    required String id,
    required String kind,
    required String title,
    required String version,
    required String attribution,
    required String sourceUrl,
    String? language,
    String? updateCheckUrl,
    String? syncToken,
  }) {
    if (broken) return Future.error(StateError('disk I/O error'));
    return super.markInstalled(
      id: id,
      kind: kind,
      title: title,
      version: version,
      attribution: attribution,
      sourceUrl: sourceUrl,
      language: language,
      updateCheckUrl: updateCheckUrl,
      syncToken: syncToken,
    );
  }
}

void main() {
  late AppDatabase db;
  late MemoryFileStore files;
  late _BrokenStore store;
  late ContentPackInstaller installer;

  /// Category ids whose hadith list answers 500.
  final down = <String>{};

  /// What the update URL answers.
  late http.Response Function() updateAnswer;
  final asked = <String>[];
  final path = DownloadService.pathFor(_henc, _henc.files.single);

  final client = MockClient((req) async {
    final p = req.url.path;
    if (p.endsWith('/categories/list/')) {
      asked.add('list');
      return http.Response(
        jsonEncode([
          for (final id in ['5', '6', '7'])
            {'id': id, 'title': 'Category $id', 'hadeeths_count': '2'},
        ]),
        200,
      );
    }
    if (p.endsWith('/hadeeths/list/')) {
      final id = req.url.queryParameters['category_id']!;
      asked.add(id);
      if (down.contains(id)) return http.Response('down', 500);
      return http.Response(
        '{"data":[{"id":"1751"},{"id":"2750"}],'
        '"meta":{"current_page":"1","last_page":1}}',
        200,
      );
    }
    if (p.endsWith('-v1.26.0.csv')) return updateAnswer();
    return http.Response('not found', 404);
  });

  Future<void> put(String rel, String text) async {
    await files.delete(rel);
    final sink = await files.openAppend(rel);
    sink.add(utf8.encode(text));
    await sink.close();
  }

  String text(String rel) => utf8.decode(files.bytesOf(rel)!);

  setUp(() async {
    db = testDatabase();
    files = MemoryFileStore();
    store = _BrokenStore(db);
    down.clear();
    asked.clear();
    updateAnswer = () => http.Response.bytes(utf8.encode(_newCsv), 200);
    installer = ContentPackInstaller(
      files: files,
      hadith: HadithImporter(db),
      store: store,
      categories: () => HadeethEncCategoryFetcher(
        client: client,
        concurrency: 1,
        wait: (_) async {},
      ),
      runner: <R>(FutureOr<R> Function() task) async => task(),
    );
    await put(path, _csv);
  });
  tearDown(() async {
    await installer.dispose();
    await db.close();
  });

  ContentUpdates updates() => ContentUpdates(
    client: client,
    files: files,
    store: store,
    installer: installer,
  );

  test('a category request that keeps failing: the hadith from the file '
      'are installed, readable and searchable without categories; importing '
      'again asks only for what is missing', () async {
    down.add('6');
    final failed = await installer.install(_henc, path);
    expect(failed.phase, InstallPhase.failed);
    expect(failed.partial, isTrue, reason: 'only the categories are missing');
    expect(failed.error, contains('1 of 3 done'));
    expect(failed.error, contains('Import again to continue'));
    expect((await store.get('hadeethenc-en'))!.version, '1.25.0');
    final repo = HadithRepository(db);
    expect(await repo.inCollection('hadeethenc-en'), isNotEmpty);
    expect(await db.select(db.hadithSearch).get(), isNotEmpty);
    expect(await db.select(db.hadithCategories).get(), isEmpty);
    expect(await repo.watchHasCategories('hadeethenc-en').first, isFalse);
    expect(asked, ['list', '5', '6', '6', '6', '6']);
    final hadithBefore = (await db.select(db.hadiths).get()).length;

    down.clear();
    asked.clear();
    final done = await installer.install(_henc, path);
    expect(done.phase, InstallPhase.done);
    expect(asked, ['list', '6', '7'], reason: 'category 5 came from last time');
    expect((await store.get('hadeethenc-en'))!.version, '1.25.0');
    expect(await db.select(db.hadiths).get(), hasLength(hadithBefore));
    for (final category in [5, 6, 7]) {
      expect(await repo.inCategory('hadeethenc-en', category), hasLength(2));
    }
    expect(await repo.watchHasCategories('hadeethenc-en').first, isTrue);
    expect(await files.exists('$path.categories'), isFalse);
  });

  test('the record fails to save: the collection is not left behind '
      'without it', () async {
    store.broken = true;
    final failed = await installer.install(_henc, path);
    expect(failed.phase, InstallPhase.failed);
    expect(await db.select(db.hadiths).get(), isEmpty);
    expect(await db.select(db.hadithCollections).get(), isEmpty);
    expect(await db.select(db.hadithCategoryLinks).get(), isEmpty);
    expect(await store.get('hadeethenc-en'), isNull);

    expect(failed.partial, isFalse);
    expect(asked, isEmpty, reason: 'no categories for a pack not stored');

    store.broken = false;
    expect((await installer.install(_henc, path)).phase, InstallPhase.done);
    expect(await db.select(db.hadiths).get(), isNotEmpty);
  });

  test('a failed re-import keeps the earlier import and its record', () async {
    await installer.install(_henc, path);
    final before = await db.select(db.hadiths).get();
    store.broken = true;
    expect((await installer.install(_henc, path)).phase, InstallPhase.failed);
    expect(await db.select(db.hadiths).get(), hasLength(before.length));
    expect((await store.get('hadeethenc-en'))!.version, '1.25.0');
    expect(await db.select(db.hadithCategories).get(), hasLength(3));

    // The categories were all fetched; the retry does not ask again.
    store.broken = false;
    asked.clear();
    expect((await installer.install(_henc, path)).phase, InstallPhase.done);
    expect(asked, ['list']);
  });

  group('update', () {
    setUp(() => installer.install(_henc, path));

    test('an answer that is not the requested version leaves the installed '
        'file alone and reports the failure', () async {
      updateAnswer = () => http.Response('<html>Maintenance</html>', 200);
      expect(await updates().update(_henc, '1.26.0'), isFalse);
      expect(text(path), _csv);
      expect(await files.exists('$path.update'), isFalse);
      expect((await store.get('hadeethenc-en'))!.version, '1.25.0');
      final progress = (await installer.progress.first)['hadeethenc-en']!;
      expect(progress.phase, InstallPhase.failed);
      expect(progress.error, contains('did not send version 1.26.0'));
    });

    test('an HTTP error is reported, not thrown', () async {
      updateAnswer = () => http.Response('gone', 404);
      expect(await updates().update(_henc, '1.26.0'), isFalse);
      expect(text(path), _csv);
      final progress = (await installer.progress.first)['hadeethenc-en']!;
      expect(progress.error, contains('404'));
    });

    test('a second update asked while one runs joins it: one download, '
        'one import', () async {
      var downloads = 0;
      updateAnswer = () {
        downloads++;
        return http.Response.bytes(utf8.encode(_newCsv), 200);
      };
      final u = updates();
      final first = u.update(_henc, '1.26.0');
      final second = u.update(_henc, '1.26.0');
      expect(await Future.wait([first, second]), [true, true]);
      expect(downloads, 1);
      expect(text(path), _newCsv);
      expect((await store.get('hadeethenc-en'))!.version, '1.26.0');
      // Finished: the next request runs again.
      expect(await u.update(_henc, '1.26.0'), isTrue);
      expect(downloads, 2);
    });

    test('an update whose import fails returns false, keeps the installed '
        'version and file, and continues without downloading again', () async {
      down.add('7');
      var downloads = 0;
      updateAnswer = () {
        downloads++;
        return http.Response.bytes(utf8.encode(_newCsv), 200);
      };
      expect(await updates().update(_henc, '1.26.0'), isFalse);
      expect(text(path), _csv, reason: 'the installed file is untouched');
      expect((await store.get('hadeethenc-en'))!.version, '1.25.0');
      expect(await db.select(db.hadiths).get(), isNotEmpty);

      down.clear();
      asked.clear();
      expect(await updates().update(_henc, '1.26.0'), isTrue);
      expect(downloads, 1);
      expect(asked, ['list', '7']);
      expect((await store.get('hadeethenc-en'))!.version, '1.26.0');
      expect(text(path), _newCsv);
      expect(await files.exists('$path.update'), isFalse);
      expect(await files.exists('$path.update.categories'), isFalse);
    });
  });
}
