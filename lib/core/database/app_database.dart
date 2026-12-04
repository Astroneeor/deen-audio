import 'package:drift/drift.dart';

import 'quran_search_index.dart';
import 'sync_columns.dart';
import 'tables/content_pack_tables.dart';
import 'tables/content_tables.dart';
import 'tables/device_tables.dart';
import 'tables/user_tables.dart';

part 'app_database.g.dart';

/// The app's single SQLite database. Opened once at startup (see
/// `openNativeConnection`) and provided through `appDatabaseProvider`; tests
/// pass an in-memory executor.
@DriftDatabase(
  include: {
    'tables/quran_search.drift', // FTS5 Quran search index
    'tables/hadith_search.drift', // FTS5 hadith search index
  },
  tables: [
    // Bundled content
    Surahs,
    Ayahs,
    // Downloaded content packs (not synced)
    ContentPacks,
    HadithCollections,
    HadithCategories,
    Hadiths,
    HadithCategoryLinks,
    QuranTranslations,
    TafsirEntries,
    WordTranslations,
    QuranWords,
    // User data (sync-ready)
    Bookmarks,
    Settings,
    Playlists,
    PlaylistItems,
    TrackStates,
    ReadingSessions,
    HadithBookmarks,
    // Device-local
    Tracks,
    DownloadItems,
    DeviceSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  /// 1: initial SQLite schema. 2: `ayah_search` FTS5 index (Quran search).
  /// 3: downloadable content packs (hadith, Quran Foundation translations,
  /// tafsir, word-by-word), the `hadith_search` index and `hadith_bookmarks`.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // A fresh install's index is filled when the Quran is first seeded.
    onCreate: (m) => m.createAll(),
    // One transaction, version included: an upgrade that is interrupted
    // (crash, power cut, an error in a later step) leaves the old schema and
    // the old version, and simply runs again at the next start. It is also
    // one commit instead of one per statement, which matters on slow disks.
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await m.create(ayahSearch);
        // Existing installs already hold the Quran: index it now.
        await rebuildAyahSearchIndex(this);
      }
      if (from < 3) {
        // New, empty tables only: nothing existing is touched.
        for (final TableInfo table in [
          contentPacks,
          hadithCollections,
          hadithCategories,
          hadiths,
          hadithCategoryLinks,
          quranTranslations,
          tafsirEntries,
          wordTranslations,
          quranWords,
          hadithBookmarks,
        ]) {
          await m.createTable(table);
        }
        await m.create(hadithSearch);
        for (final index in [
          hadithsOrder,
          quranTranslationsAyah,
          tafsirEntriesAyah,
          wordTranslationsWord,
          quranWordsAyah,
        ]) {
          await m.createIndex(index);
        }
      }
      await customStatement('PRAGMA user_version = $to');
    }),
  );
}
