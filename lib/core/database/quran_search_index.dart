import 'package:drift/drift.dart';

import '../text/arabic_search_text.dart';
import 'app_database.dart';

/// The `ayah_search` rowid of an ayah (see quran_search.drift).
int ayahSearchRowId(int surahNumber, int ayahNumber) =>
    surahNumber * 1000 + ayahNumber;

/// Rebuilds the `ayah_search` FTS5 index from the `ayahs` table in one batch
/// (all-or-nothing). Safe to call on an empty table and inside a transaction
/// or migration. The ayah text itself is only read, never changed.
Future<void> rebuildAyahSearchIndex(AppDatabase db) async {
  final ayahs = await db.select(db.ayahs).get();
  await db.batch((b) {
    b.deleteAll(db.ayahSearch);
    b.insertAll(db.ayahSearch, [
      for (final a in ayahs)
        AyahSearchCompanion.insert(
          rowid: Value(ayahSearchRowId(a.surahNumber, a.ayahNumber)),
          arabic: arabicIndexText(a.arabicText),
          translation: a.translation ?? '',
        ),
    ]);
  });
}
