/// Build-time switches for content the owner has not cleared yet. Set with
/// `--dart-define=NAME=true`; all are off by default.
class ContentFlags {
  ContentFlags._();

  /// Hisn al-Muslim's English translation and transliteration
  /// (hisnmuslim.com). Permission is pending: nothing English is bundled,
  /// and the adhkar screens show it only with `DEEN_ADHKAR_ENGLISH=true`
  /// once the pipeline has written it (`--include-english`).
  static const adhkarEnglish = bool.fromEnvironment('DEEN_ADHKAR_ENGLISH');
}
