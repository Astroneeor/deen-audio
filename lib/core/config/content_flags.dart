/// Build-time switches for content the owner has not cleared yet. Set with
/// `--dart-define=NAME=true`; all are off by default.
class ContentFlags {
  ContentFlags._();

  /// The Arabic six-book hadith packs (fawazahmed0/hadith-api: Bukhari,
  /// Muslim, Abu Dawud, Tirmidhi, Nasa'i, Ibn Majah, plus Malik). The owner
  /// has not decided on them, so they live in
  /// `assets/catalog/catalog_six_books.json`, merged into the catalog only
  /// with `DEEN_SIX_BOOK_PACKS=true`.
  static const sixBookPacks = bool.fromEnvironment('DEEN_SIX_BOOK_PACKS');

  /// Hisn al-Muslim's English translation and transliteration
  /// (hisnmuslim.com). Permission is pending: nothing English is bundled,
  /// and the adhkar screens show it only with `DEEN_ADHKAR_ENGLISH=true`
  /// once the pipeline has written it (`--include-english`).
  static const adhkarEnglish = bool.fromEnvironment('DEEN_ADHKAR_ENGLISH');
}
