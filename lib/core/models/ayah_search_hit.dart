/// One Quran search result: the ayah (text exactly as bundled) and the name
/// of its surah.
class AyahSearchHit {
  const AyahSearchHit({
    required this.surahNumber,
    required this.ayahNumber,
    required this.surahName,
    required this.surahEnglishName,
    required this.arabicText,
    this.translation,
  });

  final int surahNumber;
  final int ayahNumber;

  /// Arabic surah name, as bundled.
  final String surahName;
  final String surahEnglishName;
  final String arabicText;
  final String? translation;
}

/// The first page of matches for a search, best first.
class AyahSearchResults {
  const AyahSearchResults(this.hits, {this.hasMore = false});

  static const empty = AyahSearchResults([]);

  final List<AyahSearchHit> hits;

  /// True when more ayahs match than [hits] holds.
  final bool hasMore;
}
