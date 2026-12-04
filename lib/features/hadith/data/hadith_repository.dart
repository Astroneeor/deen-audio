import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/hadith.dart';
import '../../quran/data/search_query.dart';

/// Reads the downloaded hadith collections: collections, categories, lists,
/// single hadith and full-text search.
class HadithRepository {
  HadithRepository(this._db);

  final AppDatabase _db;

  /// Results per search.
  static const searchLimit = 50;

  /// Downloaded collections with their hadith counts, as a live list.
  Stream<List<HadithCollection>> watchCollections() {
    final count = _db.hadiths.id.count();
    final q =
        _db.select(_db.hadithCollections).join([
            leftOuterJoin(
              _db.hadiths,
              _db.hadiths.collectionId.equalsExp(_db.hadithCollections.id),
              useColumns: false,
            ),
          ])
          ..addColumns([count])
          ..groupBy([_db.hadithCollections.id])
          ..orderBy([OrderingTerm.asc(_db.hadithCollections.title)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          _collection(r.readTable(_db.hadithCollections), r.read(count) ?? 0),
      ],
    );
  }

  /// Whether [collectionId] has categories, live (HadeethEnc's are fetched
  /// after its hadith are stored, and may still be missing).
  Stream<bool> watchHasCategories(String collectionId) =>
      (_db.select(_db.hadithCategories)
            ..where((t) => t.collectionId.equals(collectionId))
            ..limit(1))
          .watch()
          .map((rows) => rows.isNotEmpty);

  /// The categories under [parentId] (top level when null), in source order.
  Future<List<HadithCategory>> categories(
    String collectionId, {
    int? parentId,
  }) async {
    final rows =
        await (_db.select(_db.hadithCategories)
              ..where(
                (t) =>
                    t.collectionId.equals(collectionId) &
                    (parentId == null
                        ? t.parentId.isNull()
                        : t.parentId.equals(parentId)),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
            .get();
    final parents = await _db
        .customSelect(
          'SELECT DISTINCT parent_id FROM hadith_categories '
          'WHERE collection_id = ? AND parent_id IS NOT NULL',
          variables: [Variable(collectionId)],
        )
        .map((r) => r.read<int>('parent_id'))
        .get();
    final withChildren = parents.toSet();
    return [
      for (final r in rows)
        HadithCategory(
          collectionId: r.collectionId,
          id: r.id,
          parentId: r.parentId,
          title: r.title,
          hadithCount: r.hadithCount,
          hasChildren: withChildren.contains(r.id),
        ),
    ];
  }

  /// The hadith of a category (or book section), in collection order.
  Future<List<HadithSummary>> inCategory(String collectionId, int categoryId) {
    final q = _db.select(_db.hadiths).join([
      innerJoin(
        _db.hadithCategoryLinks,
        _db.hadithCategoryLinks.hadithKey.equalsExp(_db.hadiths.hadithKey) &
            _db.hadithCategoryLinks.categoryId.equals(categoryId) &
            _db.hadithCategoryLinks.collectionId.equals(collectionId),
        useColumns: false,
      ),
    ])..orderBy([OrderingTerm.asc(_db.hadiths.sortOrder)]);
    return q.map((r) => _summary(r.readTable(_db.hadiths))).get();
  }

  /// Every hadith of a collection, in order (collections without categories).
  Future<List<HadithSummary>> inCollection(String collectionId) =>
      (_db.select(_db.hadiths)
            ..where((t) => t.collectionId.equals(collectionId))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .map(_summary)
          .get();

  /// The hadith [key], or null when it is not (or no longer) downloaded.
  Future<Hadith?> byKey(String key) async {
    final r = await (_db.select(
      _db.hadiths,
    )..where((t) => t.hadithKey.equals(key))).getSingleOrNull();
    return r == null ? null : toHadith(r);
  }

  /// Summaries for [keys] that are downloaded, in the order given.
  Future<List<HadithSummary>> summaries(List<String> keys) async {
    if (keys.isEmpty) return const [];
    final rows = await (_db.select(
      _db.hadiths,
    )..where((t) => t.hadithKey.isIn(keys))).get();
    final byKey = {for (final r in rows) r.hadithKey: _summary(r)};
    return [for (final k in keys) ?byKey[k]];
  }

  /// Hadith matching every term of [query] (Arabic folded, English as
  /// typed), best match first.
  Future<List<HadithSummary>> search(
    QuranSearchQuery query, {
    int limit = searchLimit,
  }) async {
    if (query.isEmpty) return const [];
    final rows = await _db
        .searchHadiths(query.toFtsMatch(latinColumn: 'english'), limit)
        .get();
    return [
      for (final r in rows)
        HadithSummary(
          key: r.hadithKey,
          collectionId: r.collectionId,
          number: r.number,
          title: r.title,
          titleArabic: r.titleArabic,
          textArabic: r.textArabic,
          textEnglish: r.textEnglish,
          collectionTitle: r.collectionTitle,
        ),
    ];
  }

  static HadithCollection _collection(HadithCollectionRow r, int count) =>
      HadithCollection(
        id: r.id,
        title: r.title,
        titleArabic: r.titleArabic,
        language: r.language,
        hadithCount: count,
      );

  static HadithSummary _summary(HadithRow r) => HadithSummary(
    key: r.hadithKey,
    collectionId: r.collectionId,
    number: r.number,
    title: r.title,
    titleArabic: r.titleArabic,
    textArabic: r.textArabic,
    textEnglish: r.textEnglish,
  );

  static Hadith toHadith(HadithRow r) => Hadith(
    key: r.hadithKey,
    collectionId: r.collectionId,
    number: r.number,
    sectionId: r.sectionId,
    title: r.title,
    titleArabic: r.titleArabic,
    textArabic: r.textArabic,
    textEnglish: r.textEnglish,
    explanation: r.explanation,
    explanationArabic: r.explanationArabic,
    benefits: r.benefits,
    benefitsArabic: r.benefitsArabic,
    grade: r.grade,
    gradeArabic: r.gradeArabic,
    grades: HadithGrade.decodeAll(r.gradesJson),
    takhrij: r.takhrij,
    takhrijArabic: r.takhrijArabic,
    link: r.link,
  );
}
