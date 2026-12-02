import '../../../core/database/app_database.dart';
import '../../../core/models/ayah_search_hit.dart';
import 'search_query.dart';

/// Full-text search over the Quran (Arabic and English) through the
/// `ayah_search` FTS5 index.
class QuranSearchRepository {
  QuranSearchRepository(this._db);

  final AppDatabase _db;

  /// Results per search; the UI shows "more" beyond this.
  static const pageSize = 50;

  /// Ayahs matching every term of [query], best match first.
  Future<AyahSearchResults> search(
    QuranSearchQuery query, {
    int limit = pageSize,
  }) async {
    if (query.isEmpty) return AyahSearchResults.empty;
    final rows = await _db.searchAyahs(query.toFtsMatch(), limit + 1).get();
    return AyahSearchResults(
      [
        for (final r in rows.take(limit))
          AyahSearchHit(
            surahNumber: r.surahNumber,
            ayahNumber: r.ayahNumber,
            surahName: r.surahName,
            surahEnglishName: r.englishName,
            arabicText: r.arabicText,
            translation: r.translation,
          ),
      ],
      hasMore: rows.length > limit,
    );
  }
}
