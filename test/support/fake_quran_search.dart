import 'package:deen_audio/core/models/ayah_search_hit.dart';
import 'package:deen_audio/features/quran/data/quran_search_repository.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';

/// Fixture hits for search UI tests and design renders.
const searchFixtureHits = [
  AyahSearchHit(
    surahNumber: 1,
    ayahNumber: 3,
    surahName: 'الفاتحة',
    surahEnglishName: 'Al-Faatiha',
    arabicText: 'ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
    translation: 'The Entirely Merciful, the Especially Merciful,',
  ),
  AyahSearchHit(
    surahNumber: 7,
    ayahNumber: 156,
    surahName: 'الأعراف',
    surahEnglishName: "Al-A'raaf",
    arabicText: 'قَالَ عَذَابِىٓ أُصِيبُ بِهِۦ مَنْ أَشَآءُ ۖ وَرَحْمَتِى '
        'وَسِعَتْ كُلَّ شَىْءٍ',
    translation: '[Allah] said, "My punishment - I afflict with it whom I '
        'will, but My mercy encompasses all things."',
  ),
  AyahSearchHit(
    surahNumber: 21,
    ayahNumber: 107,
    surahName: 'الأنبياء',
    surahEnglishName: 'Al-Anbiyaa',
    arabicText: 'وَمَآ أَرْسَلْنَـٰكَ إِلَّا رَحْمَةً لِّلْعَـٰلَمِينَ',
    translation: 'And We have not sent you, [O Muhammad], except as a mercy '
        'to the worlds.',
  ),
];

/// Matches [searchFixtureHits] by translation substring (Latin terms) and
/// records every query it receives.
class FakeQuranSearchRepository implements QuranSearchRepository {
  final queries = <String>[];

  @override
  Future<AyahSearchResults> search(QuranSearchQuery query,
      {int limit = QuranSearchRepository.pageSize}) async {
    queries.add(query.toFtsMatch());
    if (query.isEmpty) return AyahSearchResults.empty;
    final hits = [
      for (final h in searchFixtureHits)
        if (query.latinTerms.every(
                (t) => h.translation!.toLowerCase().contains(t)) &&
            (query.arabicTerms.isEmpty || query.latinTerms.isEmpty))
          h,
    ];
    return AyahSearchResults(hits);
  }
}
