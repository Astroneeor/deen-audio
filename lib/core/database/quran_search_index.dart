import 'package:drift/drift.dart';

import '../text/arabic_search_text.dart';
import 'app_database.dart';

/// The `ayah_search` rowid of an ayah (see quran_search.drift).
int ayahSearchRowId(int surahNumber, int ayahNumber) =>
    surahNumber * 1000 + ayahNumber;

/// The layout of the `ayah_search` index this app version builds, recorded
/// in `device_settings` under [ayahSearchFormatKey] by every rebuild.
///
/// 1 (or no record): FTS5 with 2- and 3-letter prefix indexes.
/// 2: no prefix indexes (about 1.9 MB smaller).
///
/// The table is derived data, so a new format needs no schema version: the
/// next rebuild re-creates it (see QuranRepository.upgradeSearchIndex).
const ayahSearchFormat = '2';
const ayahSearchFormatKey = 'quran.searchIndexFormat';

/// Rebuilds the `ayah_search` FTS5 index from the `ayahs` table: the table
/// is dropped and created again with the current definition (so an index
/// made by an earlier app version takes the current [ayahSearchFormat]),
/// filled, and the format recorded, all in one transaction (all-or-nothing).
/// Safe to call on an empty table and inside a transaction or migration.
/// The ayah text itself is only read, never changed.
Future<void> rebuildAyahSearchIndex(AppDatabase db) async {
  final ayahs = await db.select(db.ayahs).get();
  await db.transaction(() async {
    await db.customStatement('DROP TABLE IF EXISTS ayah_search');
    await db.customStatement(
      'CREATE VIRTUAL TABLE "ayah_search" USING ${db.ayahSearch.moduleAndArgs}',
    );
    await db.batch((b) {
      b.insertAll(db.ayahSearch, [
        for (final a in ayahs)
          AyahSearchCompanion.insert(
            rowid: Value(ayahSearchRowId(a.surahNumber, a.ayahNumber)),
            arabic: arabicIndexText(a.arabicText),
            translation: a.translation ?? '',
          ),
      ]);
    });
    await db
        .into(db.deviceSettings)
        .insertOnConflictUpdate(
          DeviceSettingsCompanion.insert(
            key: ayahSearchFormatKey,
            value: ayahSearchFormat,
          ),
        );
  });
}
