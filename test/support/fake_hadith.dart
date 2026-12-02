import 'package:deen_audio/core/models/content_pack.dart';
import 'package:deen_audio/core/models/hadith.dart';
import 'package:deen_audio/features/downloads/providers/content_providers.dart';
import 'package:deen_audio/features/hadith/data/hadith_bookmark_repository.dart';
import 'package:deen_audio/features/hadith/data/hadith_repository.dart';
import 'package:deen_audio/features/hadith/providers/hadith_providers.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';

/// Fixture hadith for UI tests and design renders. Abridged test text in
/// HadeethEnc's shape, not a copy of its published entry.
const fixtureHadith = Hadith(
  key: 'hadeethenc-en:3140',
  collectionId: 'hadeethenc-en',
  number: '3140',
  title: 'Actions are only by intentions',
  titleArabic: 'إنما الأعمال بالنيات',
  textArabic:
      'عَنْ عُمَرَ بْنِ الْخَطَّابِ رَضِيَ اللهُ عَنْهُ قَالَ: سَمِعْتُ '
      'رَسُولَ اللهِ صَلَّى اللهُ عَلَيْهِ وَسَلَّمَ يَقُولُ: «إِنَّمَا '
      'الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى»',
  textEnglish:
      "'Umar ibn al-Khattāb (may Allah be pleased with him) reported that "
      'he heard the Messenger of Allah (may Allah\'s peace and blessings be '
      'upon him) say: "Actions are only by intentions, and every person '
      'will have only what he intended."',
  explanation:
      'The Prophet (may Allah\'s peace and blessings be upon him) explained '
      'that every deed depends on its intention.',
  benefits:
      'Sincerity is a condition of every deed.\r\nA deed is judged by '
      'its intention.',
  grade: '[Authentic]',
  gradeArabic: 'صحيح',
  takhrij: '[Agreed upon]',
  takhrijArabic: 'متفق عليه',
  link: 'https://hadeethenc.com/en/browse/hadith/3140',
);

const fixtureCollection = HadithCollection(
  id: 'hadeethenc-en',
  title: 'Encyclopedia of Translated Prophetic Hadiths',
  titleArabic: 'موسوعة الأحاديث النبوية المترجمة',
  language: 'en',
  hadithCount: 2328,
);

const fixtureCategories = [
  HadithCategory(
    collectionId: 'hadeethenc-en',
    id: 3,
    title: 'The Creed',
    hadithCount: 471,
    hasChildren: true,
  ),
  HadithCategory(
    collectionId: 'hadeethenc-en',
    id: 5,
    title: 'Virtues and Manners',
    hadithCount: 751,
  ),
];

HadithSummary _summary(Hadith h) => HadithSummary(
  key: h.key,
  collectionId: h.collectionId,
  number: h.number,
  title: h.title,
  textArabic: h.textArabic,
  textEnglish: h.textEnglish,
  collectionTitle: fixtureCollection.title,
);

/// In-memory [HadithRepository] over the fixtures.
class FakeHadithRepository implements HadithRepository {
  FakeHadithRepository({this.empty = false});

  final bool empty;

  @override
  Stream<List<HadithCollection>> watchCollections() =>
      Stream.value(empty ? const [] : const [fixtureCollection]);

  @override
  Future<List<HadithCategory>> categories(String id, {int? parentId}) async =>
      parentId == null ? fixtureCategories : const [];

  @override
  Future<List<HadithSummary>> inCategory(String id, int categoryId) async =>
      [_summary(fixtureHadith)];

  @override
  Future<List<HadithSummary>> inCollection(String id) async =>
      [_summary(fixtureHadith)];

  @override
  Future<Hadith?> byKey(String key) async =>
      key == fixtureHadith.key ? fixtureHadith : null;

  @override
  Future<List<HadithSummary>> summaries(List<String> keys) async => [
    for (final k in keys)
      if (k == fixtureHadith.key) _summary(fixtureHadith),
  ];

  @override
  Future<List<HadithSummary>> search(
    QuranSearchQuery query, {
    int limit = 50,
  }) async =>
      query.latinTerms.any((t) => 'intentions'.startsWith(t))
      ? [_summary(fixtureHadith)]
      : const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// In-memory [HadithBookmarkRepository].
class FakeHadithBookmarks implements HadithBookmarkRepository {
  final keys = BehaviorSubject<List<String>>.seeded(const []);

  @override
  Stream<List<String>> watchKeys() => keys.stream;

  @override
  Future<void> toggle(String hadithKey) async {
    final now = [...keys.value];
    now.contains(hadithKey) ? now.remove(hadithKey) : now.insert(0, hadithKey);
    keys.add(now);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final fixtureHadithPack = InstalledPack(
  id: 'hadeethenc-en',
  kind: 'hadithCollection',
  title: fixtureCollection.title,
  version: '1.25.0',
  attribution: 'HadeethEnc.com',
  sourceUrl: 'https://hadeethenc.com/en',
  updateCheckUrl: 'https://hadeethenc.com/en/check/en/v1.25.0',
  installedAt: DateTime.utc(2026, 12, 1),
);

/// Overrides for the hadith screens over the fixtures.
List<Override> hadithOverrides({bool empty = false, FakeHadithBookmarks? b}) => [
  hadithRepositoryProvider.overrideWithValue(
    FakeHadithRepository(empty: empty),
  ),
  hadithBookmarkRepositoryProvider.overrideWithValue(
    b ?? FakeHadithBookmarks(),
  ),
  installedPacksProvider.overrideWith(
    (ref) => Stream.value(empty ? const [] : [fixtureHadithPack]),
  ),
];
