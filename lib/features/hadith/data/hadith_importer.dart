import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/models/hadith.dart';
import 'hadith_import.dart';

/// Writes a parsed collection ([HadithImport]) into the hadith tables and
/// its search index, replacing any earlier import of the same collection in
/// one transaction (all or nothing). Hadith bookmarks are keyed by hadith
/// key, so they survive.
class HadithImporter {
  HadithImporter(this._db);

  final AppDatabase _db;

  /// [record], when given, runs in the same transaction after the rows are
  /// written (the installer records the pack there), so the content and its
  /// record are committed together or not at all.
  Future<void> write(HadithImport data, {Future<void> Function()? record}) =>
      _db.transaction(() async {
        await remove(data.collectionId);
        final maxId = await _db
            .customSelect('SELECT COALESCE(MAX(id), 0) AS m FROM hadiths')
            .getSingle();
        final base = maxId.read<int>('m') + 1;
        await _db.batch((b) {
          b.insert(
            _db.hadithCollections,
            HadithCollectionsCompanion.insert(
              id: data.collectionId,
              title: data.title,
              titleArabic: Value(data.titleArabic),
              language: data.language,
            ),
          );
          b.insertAll(_db.hadithCategories, [
            for (final c in data.categories)
              HadithCategoriesCompanion.insert(
                collectionId: data.collectionId,
                id: c.id,
                parentId: Value(c.parentId),
                title: c.title,
                hadithCount: Value(c.hadithCount),
                sortOrder: Value(c.sortOrder),
              ),
          ]);
          b.insertAll(_db.hadiths, [
            for (final (i, row) in data.hadiths.indexed)
              _companion(row.hadith, base + i, row.sortOrder),
          ]);
          b.insertAll(_db.hadithSearch, [
            for (final (i, row) in data.hadiths.indexed)
              HadithSearchCompanion.insert(
                rowid: Value(base + i),
                arabic: row.searchArabic,
                english: row.searchEnglish,
              ),
          ]);
          b.insertAll(_db.hadithCategoryLinks, [
            for (final (category, key) in data.links)
              HadithCategoryLinksCompanion.insert(
                collectionId: data.collectionId,
                categoryId: category,
                hadithKey: key,
              ),
          ], mode: InsertMode.insertOrIgnore);
        });
        await record?.call();
      });

  /// Removes a collection's hadith, categories, links and index rows.
  Future<void> remove(String collectionId) => _db.transaction(() async {
    await _db.customStatement(
      'DELETE FROM hadith_search WHERE rowid IN '
      '(SELECT id FROM hadiths WHERE collection_id = ?)',
      [collectionId],
    );
    await (_db.delete(
      _db.hadiths,
    )..where((t) => t.collectionId.equals(collectionId))).go();
    await (_db.delete(
      _db.hadithCategories,
    )..where((t) => t.collectionId.equals(collectionId))).go();
    await (_db.delete(
      _db.hadithCategoryLinks,
    )..where((t) => t.collectionId.equals(collectionId))).go();
    await (_db.delete(
      _db.hadithCollections,
    )..where((t) => t.id.equals(collectionId))).go();
  });

  static HadithsCompanion _companion(Hadith h, int id, int sortOrder) =>
      HadithsCompanion.insert(
        id: Value(id),
        collectionId: h.collectionId,
        hadithKey: h.key,
        number: h.number,
        sortOrder: sortOrder,
        sectionId: Value(h.sectionId),
        title: Value(h.title),
        titleArabic: Value(h.titleArabic),
        textArabic: Value(h.textArabic),
        textEnglish: Value(h.textEnglish),
        explanation: Value(h.explanation),
        explanationArabic: Value(h.explanationArabic),
        benefits: Value(h.benefits),
        benefitsArabic: Value(h.benefitsArabic),
        grade: Value(h.grade),
        gradeArabic: Value(h.gradeArabic),
        gradesJson: Value(HadithGrade.encodeAll(h.grades)),
        takhrij: Value(h.takhrij),
        takhrijArabic: Value(h.takhrijArabic),
        link: Value(h.link),
      );
}
