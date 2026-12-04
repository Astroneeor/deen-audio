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
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/memory_file_store.dart';
import 'support/test_database.dart';

final _csv = File('test/fixtures/hadeethenc_sample.csv').readAsStringSync();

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
      url: _csvUrl,
      fileName: 'HadeethEnc.com_en-v1.25.0.csv',
    ),
  ],
);

final _csvUrl = Uri.parse('https://hadeethenc.com/downloads/csv/x.csv');

/// Recorded API answers: one category holding every hadith.
Future<http.Response> _api(http.Request req) async {
  final path = req.url.path;
  if (path.endsWith('/categories/list/')) {
    return http.Response(
      '[{"id":"5","title":"Virtues","hadeeths_count":"3","parent_id":null}]',
      200,
    );
  }
  if (path.endsWith('/hadeeths/list/')) {
    return http.Response(
      '{"data":[{"id":"1751"},{"id":"2750"}],'
      '"meta":{"current_page":"1","last_page":1}}',
      200,
    );
  }
  if (path.contains('/check/')) {
    return http.Response(
      '<meta name="description" content="There is a new version (v1.26.0) '
      'of the translation &#039;en&#039;">',
      200,
    );
  }
  if (path.endsWith('-v1.26.0.csv')) {
    return http.Response.bytes(
      utf8.encode(_csv.replaceAll('v1.25.0', 'v1.26.0')),
      200,
    );
  }
  return http.Response('not found', 404);
}

void main() {
  late AppDatabase db;
  late MemoryFileStore files;
  late ContentPackStore store;
  late ContentPackInstaller installer;
  final client = MockClient(_api);
  final path = DownloadService.pathFor(_henc, _henc.files.single);

  setUp(() async {
    db = testDatabase();
    files = MemoryFileStore();
    store = ContentPackStore(db);
    installer = ContentPackInstaller(
      files: files,
      hadith: HadithImporter(db),
      store: store,
      categories: () => HadeethEncCategoryFetcher(client: client),
      runner: <R>(FutureOr<R> Function() task) async => task(),
    );
    final sink = await files.openAppend(path);
    sink.add(utf8.encode(_csv));
    await sink.close();
  });
  tearDown(() async {
    await installer.dispose();
    await db.close();
  });

  test('an Arabic pack imports once both editions are there, searching '
      'the no-diacritics one and keeping the grades', () async {
    final pack = CatalogPack(
      id: 'fawaz-ara-test',
      kind: PackKind.hadithCollection,
      title: 'Test',
      sourceName: 'fawazahmed0/hadith-api',
      sourceUrl: 'https://github.com/fawazahmed0/hadith-api',
      version: 'df57907',
      attribution: 'fawazahmed0/hadith-api (Unlicense)',
      language: 'ar',
      format: PackFormat.fawazEdition,
      files: [
        for (final n in ['ara-test', 'ara-test1'])
          CatalogFile(
            id: n,
            title: n,
            url: Uri.parse('https://cdn.example/$n.min.json'),
            fileName: '$n.min.json',
          ),
      ],
    );
    String edition(String text) => jsonEncode({
      'metadata': {
        'name': 'Test',
        'sections': {'1': 'Book'},
      },
      'hadiths': [
        {
          'hadithnumber': 1,
          'text': text,
          'grades': [
            {'name': 'Al-Albani', 'grade': 'Sahih'},
          ],
          'reference': {'book': 1, 'hadith': 1},
        },
      ],
    });
    String at(CatalogFile f) => DownloadService.pathFor(pack, f);
    Future<void> put(CatalogFile f, String text) async {
      final sink = await files.openAppend(at(f));
      sink.add(utf8.encode(edition(text)));
      await sink.close();
    }

    await put(pack.files.first, 'إِنَّمَا الأَعْمَالُ');
    await installer.installWhenComplete(pack, at);
    expect(await store.get(pack.id), isNull, reason: 'search edition missing');

    await put(pack.files.last, 'انما الاعمال بالنيات');
    await installer.installWhenComplete(pack, at);
    final repo = HadithRepository(db);
    final h = (await repo.byKey('fawaz-ara-test:1'))!;
    expect(h.textArabic, 'إِنَّمَا الأَعْمَالُ', reason: 'shown as published');
    expect(h.grades.single.scholar, 'Al-Albani');
    // Only the search edition has this word.
    final hits = await repo.search(QuranSearchQuery.parse('بالنيات'));
    expect(hits.map((x) => x.key), ['fawaz-ara-test:1']);
  });

  test('content packs are stored under content/, audio under audio/', () {
    expect(path, 'content/hadeethenc-en/HadeethEnc.com_en-v1.25.0.csv');
  });

  test('imports the file, its categories and records the version', () async {
    final phases = <InstallPhase>[];
    final sub = installer.progress.listen((m) {
      final phase = m['hadeethenc-en']?.phase;
      if (phase != null && (phases.isEmpty || phases.last != phase)) {
        phases.add(phase);
      }
    });
    await installer.install(_henc, path);
    await pumpEventQueue();
    await sub.cancel();
    expect(phases, [
      InstallPhase.parsing,
      InstallPhase.writing, // the hadith from the file, before categories
      InstallPhase.categories,
      InstallPhase.writing,
      InstallPhase.done,
    ]);
    final pack = await store.get('hadeethenc-en');
    expect(pack!.version, '1.25.0');
    expect(pack.credit, 'HadeethEnc.com · v1.25.0');
    expect(pack.updateCheckUrl, 'https://hadeethenc.com/en/check/en/v1.25.0');
    final repo = HadithRepository(db);
    expect((await repo.inCategory('hadeethenc-en', 5)), hasLength(2));
  });

  test('a failed import is reported, not thrown', () async {
    final sink = await files.openAppend('content/bad.csv');
    sink.add(utf8.encode('nonsense'));
    await sink.close();
    await installer.install(_henc, 'content/bad.csv');
    final last = await installer.progress.first;
    expect(last['hadeethenc-en']!.phase, InstallPhase.failed);
    expect(await store.get('hadeethenc-en'), isNull);
  });

  test('uninstall removes the imported collection and its record', () async {
    await installer.install(_henc, path);
    await installer.uninstall(_henc);
    expect(await store.get('hadeethenc-en'), isNull);
    expect(await db.select(db.hadiths).get(), isEmpty);
  });

  test('update check reads HadeethEnc\'s page; update re-imports', () async {
    await installer.install(_henc, path);
    final updates = ContentUpdates(
      client: client,
      files: files,
      store: store,
      installer: installer,
    );
    final check = await updates.check((await store.get('hadeethenc-en'))!);
    expect(check.status, UpdateStatus.available);
    expect(check.latest, '1.26.0');
    expect((await store.get('hadeethenc-en'))!.hasUpdate, isTrue);

    await updates.update(_henc, '1.26.0');
    final pack = await store.get('hadeethenc-en');
    expect(pack!.version, '1.26.0');
    expect(pack.hasUpdate, isFalse);
    expect(await files.exists('$path.update'), isFalse);
  });

  test('parseCheckPage understands both answers', () {
    expect(
      ContentUpdates.parseCheckPage(
        "The verion &#039;1.25.0&#039; of the translation is up to date ✓",
      ).status,
      UpdateStatus.upToDate,
    );
    expect(
      ContentUpdates.parseCheckPage('<html>maintenance</html>').status,
      UpdateStatus.unknown,
    );
  });
}
