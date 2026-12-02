import 'package:drift/drift.dart';

import 'quran_search_index.dart';
import 'sync_columns.dart';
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
  },
  tables: [
    // Bundled content
    Surahs,
    Ayahs,
    // User data (sync-ready)
    Bookmarks,
    Settings,
    Playlists,
    PlaylistItems,
    TrackStates,
    ReadingSessions,
    // Device-local
    Tracks,
    DownloadItems,
    DeviceSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  /// 1: initial SQLite schema. 2: `ayah_search` FTS5 index (Quran search).
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // A fresh install's index is filled when the Quran is first seeded.
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.create(ayahSearch);
        // Existing installs already hold the Quran: index it now.
        await rebuildAyahSearchIndex(this);
      }
    },
  );
}
