import 'package:drift/drift.dart';

import '../sync_columns.dart';

// Downloaded content packs (schema v3): hadith collections and Quran
// Foundation resources the user chose to download. Content, not user data:
// never synced, re-importable from the source, and replaced as a whole when
// a pack is updated. Texts are stored exactly as the source published them.

/// One installed content pack and where it stands.
@DataClassName('ContentPackRow')
class ContentPacks extends Table {
  /// Catalog pack id (`hadeethenc-en`) or `qf-<group>-<id>` for Quran
  /// Foundation resources.
  TextColumn get id => text()();

  /// `PackKind` name: hadithCollection | quranTranslation | tafsir |
  /// wordByWord.
  TextColumn get kind => text()();
  TextColumn get title => text()();
  TextColumn get language => text().nullable()();

  /// The source's version of what was imported (e.g. `1.25.0`).
  TextColumn get version => text()();

  /// The credit the source asks for, shown wherever the content is.
  TextColumn get attribution => text()();
  TextColumn get sourceUrl => text()();

  /// Where a newer version is announced (HadeethEnc check page); null when
  /// the source is pinned or synced another way.
  TextColumn get updateCheckUrl => text().nullable()();
  IntColumn get installedAt => integer().map(const UtcDateTimeConverter())();

  /// Last update check or Content Sync run (UTC).
  IntColumn get checkedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  /// Newest version the last update check reported, if newer.
  TextColumn get latestVersion => text().nullable()();

  /// Quran Foundation Content Sync checkpoint (`next_sync_token`).
  TextColumn get syncToken => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A hadith collection (one per hadith pack).
@DataClassName('HadithCollectionRow')
class HadithCollections extends Table {
  /// The pack id.
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get titleArabic => text().nullable()();

  /// en (HadeethEnc English) or ar (Arabic-only editions).
  TextColumn get language => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Topic categories (HadeethEnc's tree) or book sections (Arabic editions).
@DataClassName('HadithCategoryRow')
class HadithCategories extends Table {
  TextColumn get collectionId => text()();
  IntColumn get id => integer()();
  IntColumn get parentId => integer().nullable()();
  TextColumn get title => text()();
  IntColumn get hadithCount => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {collectionId, id};
}

/// One hadith. `id` is the FTS rowid; `hadith_key` is the stable key
/// bookmarks use (`<collection>:<number>`).
@DataClassName('HadithRow')
@TableIndex(name: 'hadiths_order', columns: {#collectionId, #sortOrder})
class Hadiths extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get collectionId => text()();
  TextColumn get hadithKey => text().unique()();

  /// The source's own number, as displayed.
  TextColumn get number => text()();
  IntColumn get sortOrder => integer()();

  /// Book section (Arabic editions).
  IntColumn get sectionId => integer().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get titleArabic => text().nullable()();
  TextColumn get textArabic => text().nullable()();
  TextColumn get textEnglish => text().nullable()();
  TextColumn get explanation => text().nullable()();
  TextColumn get explanationArabic => text().nullable()();

  /// Benefits, one per line, as published.
  TextColumn get benefits => text().nullable()();
  TextColumn get benefitsArabic => text().nullable()();
  TextColumn get grade => text().nullable()();
  TextColumn get gradeArabic => text().nullable()();

  /// Scholars' grades as JSON `[{"name": …, "grade": …}]` (Arabic editions).
  TextColumn get gradesJson => text().nullable()();
  TextColumn get takhrij => text().nullable()();
  TextColumn get takhrijArabic => text().nullable()();

  /// The hadith's page at the source.
  TextColumn get link => text().nullable()();
}

/// Which hadith a category holds (HadeethEnc: including its subcategories,
/// as the source lists them).
@DataClassName('HadithCategoryLinkRow')
class HadithCategoryLinks extends Table {
  TextColumn get collectionId => text()();
  IntColumn get categoryId => integer()();
  TextColumn get hadithKey => text()();

  @override
  Set<Column> get primaryKey => {collectionId, categoryId, hadithKey};
}

/// Quran Foundation translations, one row per ayah (Content Sync records).
@DataClassName('QuranTranslationRow')
@TableIndex(name: 'quran_translations_ayah', columns: {#resourceId, #surah, #ayah})
class QuranTranslations extends Table {
  IntColumn get resourceId => integer()();

  /// The record's id at Quran Foundation (`record_key`).
  IntColumn get recordId => integer()();
  IntColumn get surah => integer()();
  IntColumn get ayah => integer()();
  TextColumn get body => text()();

  /// `foot_notes` as JSON, when there are any.
  TextColumn get footnotesJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {resourceId, recordId};
}

/// Quran Foundation tafsir rows; one row may cover several ayahs.
@DataClassName('TafsirEntryRow')
@TableIndex(name: 'tafsir_entries_ayah', columns: {#resourceId, #surah, #ayahFrom})
class TafsirEntries extends Table {
  IntColumn get resourceId => integer()();
  IntColumn get recordId => integer()();
  IntColumn get surah => integer()();
  IntColumn get ayahFrom => integer()();
  IntColumn get ayahTo => integer()();

  /// HTML, as published.
  TextColumn get body => text()();

  @override
  Set<Column> get primaryKey => {resourceId, recordId};
}

/// Quran Foundation word-by-word translations, keyed by QF word id.
@DataClassName('WordTranslationRow')
@TableIndex(name: 'word_translations_word', columns: {#resourceId, #wordId})
class WordTranslations extends Table {
  IntColumn get resourceId => integer()();
  IntColumn get recordId => integer()();
  IntColumn get wordId => integer()();
  TextColumn get body => text()();

  @override
  Set<Column> get primaryKey => {resourceId, recordId};
}

/// Where each QF word id sits (from the `quran_core` snapshot): only the
/// position is kept; the displayed Quran text stays Tanzil's.
@DataClassName('QuranWordRow')
@TableIndex(name: 'quran_words_ayah', columns: {#surah, #ayah})
class QuranWords extends Table {
  IntColumn get wordId => integer()();
  IntColumn get surah => integer()();
  IntColumn get ayah => integer()();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {wordId};
}
