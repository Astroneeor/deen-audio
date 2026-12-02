import 'dart:io';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/hadith/data/hadeethenc_parser.dart';
import 'package:deen_audio/features/hadith/data/hadith_bookmark_repository.dart';
import 'package:deen_audio/features/hadith/data/hadith_import.dart';
import 'package:deen_audio/features/hadith/data/hadith_importer.dart';
import 'package:deen_audio/features/hadith/data/hadith_repository.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

HadithImport _sample() => HadeethEncParser.parse(
  File('test/fixtures/hadeethenc_sample.csv').readAsStringSync(),
  collectionId: 'hadeethenc-en',
  title: 'HadeethEnc.com',
).withCategories(
  const [
    CategoryImport(id: 4, title: 'Jurisprudence', hadithCount: 3),
    CategoryImport(id: 40, parentId: 4, title: 'Funerals', hadithCount: 1),
  ],
  const [
    (4, 'hadeethenc-en:1751'),
    (4, 'hadeethenc-en:2750'),
    (40, 'hadeethenc-en:1751'),
    (40, 'hadeethenc-en:9999'), // unknown: harmless
  ],
);

void main() {
  late AppDatabase db;
  late HadithRepository repo;

  setUp(() async {
    db = testDatabase();
    repo = HadithRepository(db);
    await HadithImporter(db).write(_sample());
  });
  tearDown(() => db.close());

  test('lists the collection with its hadith count', () async {
    final collections = await repo.watchCollections().first;
    expect(collections.single.id, 'hadeethenc-en');
    expect(collections.single.hadithCount, 3);
  });

  test('browses categories and their hadith', () async {
    final top = await repo.categories('hadeethenc-en');
    expect(top.single.title, 'Jurisprudence');
    expect(top.single.hasChildren, isTrue);
    final sub = await repo.categories('hadeethenc-en', parentId: 4);
    expect(sub.single.title, 'Funerals');
    final list = await repo.inCategory('hadeethenc-en', 4);
    expect(list.map((h) => h.number), ['1751', '2750']);
  });

  test('reads a hadith with every field as imported', () async {
    final h = await repo.byKey('hadeethenc-en:1751');
    final src = _sample().hadiths.first.hadith;
    expect(h!.textArabic, src.textArabic);
    expect(h.textEnglish, src.textEnglish);
    expect(h.benefits, src.benefits);
    expect(h.grade, src.grade);
    expect(h.takhrij, src.takhrij);
    expect(h.benefitLines, isNotEmpty);
  });

  test('searches English and folded Arabic', () async {
    final en = await repo.search(QuranSearchQuery.parse('camphor'));
    expect(en.map((h) => h.number), contains('1751'));
    // Typed without tashkeel; the text has it.
    final ar = await repo.search(QuranSearchQuery.parse('كافور'));
    expect(ar.map((h) => h.number), contains('1751'));
    expect(ar.first.collectionTitle, 'HadeethEnc.com');
  });

  test('re-importing replaces the collection and its index', () async {
    await HadithImporter(db).write(_sample());
    expect((await db.select(db.hadiths).get()), hasLength(3));
    expect((await db.select(db.hadithSearch).get()), hasLength(3));
    await HadithImporter(db).remove('hadeethenc-en');
    expect(await db.select(db.hadiths).get(), isEmpty);
    expect(await db.select(db.hadithSearch).get(), isEmpty);
    expect(await db.select(db.hadithCategoryLinks).get(), isEmpty);
  });

  test('bookmarks toggle, soft-delete and revive the same row', () async {
    final bookmarks = HadithBookmarkRepository(
      db,
      SyncStamper(session: const LocalAuthSession(deviceId: 'd1')),
    );
    await bookmarks.toggle('hadeethenc-en:1751');
    expect(await bookmarks.watchKeys().first, ['hadeethenc-en:1751']);
    final id = (await db.select(db.hadithBookmarks).getSingle()).id;
    await bookmarks.toggle('hadeethenc-en:1751');
    expect(await bookmarks.watchKeys().first, isEmpty);
    await bookmarks.toggle('hadeethenc-en:1751');
    final row = await db.select(db.hadithBookmarks).getSingle();
    expect(row.id, id);
    expect(row.deletedAt, isNull);
    expect(row.deviceId, 'd1');
    // Survives re-importing the collection.
    await HadithImporter(db).write(_sample());
    final saved = await repo.summaries(await bookmarks.watchKeys().first);
    expect(saved.single.number, '1751');
  });
}
