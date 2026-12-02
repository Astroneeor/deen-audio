import '../../../core/models/hadith.dart';
import '../../../core/text/arabic_search_text.dart';

/// A category or section to import.
class CategoryImport {
  const CategoryImport({
    required this.id,
    required this.title,
    this.parentId,
    this.hadithCount = 0,
    this.sortOrder = 0,
  });

  final int id;
  final int? parentId;
  final String title;
  final int hadithCount;
  final int sortOrder;
}

/// A hadith to import, with its search text already folded (so the costly
/// part runs on the parsing isolate, not the UI isolate).
class HadithImportRow {
  /// [searchTextArabic], when given, is indexed for Arabic search instead
  /// of the displayed text (e.g. an edition without diacritics).
  HadithImportRow(this.hadith, this.sortOrder, {String? searchTextArabic})
    : searchArabic = [
        hadith.titleArabic,
        searchTextArabic ?? hadith.textArabic,
      ].whereType<String>().map(arabicIndexText).join(' '),
      searchEnglish = [
        hadith.title,
        hadith.textEnglish,
        hadith.explanation,
      ].whereType<String>().join('\n');

  final Hadith hadith;
  final int sortOrder;
  final String searchArabic;
  final String searchEnglish;
}

/// Everything one collection import writes. Built off the UI isolate by a
/// parser (HadeethEnc CSV, Arabic edition JSON), written by HadithImporter.
class HadithImport {
  const HadithImport({
    required this.collectionId,
    required this.title,
    required this.language,
    required this.version,
    required this.hadiths,
    this.titleArabic,
    this.categories = const [],
    this.links = const [],
  });

  final String collectionId;
  final String title;
  final String? titleArabic;
  final String language;

  /// The source's version of the imported data.
  final String version;
  final List<HadithImportRow> hadiths;
  final List<CategoryImport> categories;

  /// (category id, hadith key).
  final List<(int, String)> links;

  HadithImport withCategories(
    List<CategoryImport> categories,
    List<(int, String)> links,
  ) => HadithImport(
    collectionId: collectionId,
    title: title,
    titleArabic: titleArabic,
    language: language,
    version: version,
    hadiths: hadiths,
    categories: categories,
    links: links,
  );
}

/// Empty or whitespace-only source fields are stored as null.
String? nonEmpty(String? s) => s == null || s.trim().isEmpty ? null : s;
