import '../../../core/models/hadith.dart';
import 'csv_reader.dart';
import 'hadith_import.dart';

/// Parses HadeethEnc.com's versioned CSV export
/// (`HadeethEnc.com_<lang>-v<version>.csv`).
///
/// The file opens with a quoted comment block (source, version, "please
/// don't remove") followed by the header row:
/// `id,title_ar,title,hadith_text_ar,hadith_text,explanation_ar,explanation,
/// benefits_ar,benefits,grade_ar,takhrij_ar,grade,takhrij,lang,link`.
///
/// Every text is kept exactly as published (HadeethEnc's terms: republish
/// unmodified). The CSV has no categories; they come from the categories
/// API (see HadeethEncCategoryFetcher).
class HadeethEncParser {
  HadeethEncParser._();

  static const columns = [
    'id',
    'title_ar',
    'title',
    'hadith_text_ar',
    'hadith_text',
    'explanation_ar',
    'explanation',
    'benefits_ar',
    'benefits',
    'grade_ar',
    'takhrij_ar',
    'grade',
    'takhrij',
    'lang',
    'link',
  ];

  static final _version = RegExp(r'\(v(\d+(?:\.\d+)*)\)');

  /// The version named in the file's comment block, or null.
  static String? versionOf(String csv) {
    final head = csv.length > 2000 ? csv.substring(0, 2000) : csv;
    return _version.firstMatch(head)?.group(1);
  }

  /// Parses [csv] into a collection [collectionId] titled [title].
  /// Throws [FormatException] when the header is not the expected one, a
  /// row has the wrong number of fields or an id is repeated.
  static HadithImport parse(
    String csv, {
    required String collectionId,
    required String title,
    String language = 'en',
  }) {
    final records = readCsv(csv);
    final headerAt = records.indexWhere(
      (r) => r.isNotEmpty && r.first == 'id',
    );
    if (headerAt < 0) throw const FormatException('HadeethEnc: no header row');
    final header = records[headerAt];
    for (var i = 0; i < columns.length; i++) {
      if (i >= header.length || header[i] != columns[i]) {
        throw FormatException('HadeethEnc: unexpected column ${i + 1}');
      }
    }
    final version =
        versionOf(csv) ??
        (throw const FormatException('HadeethEnc: no version in the file'));
    final seen = <String>{};
    final rows = <HadithImportRow>[];
    for (final r in records.skip(headerAt + 1)) {
      if (r.length == 1 && r.first.isEmpty) continue; // trailing newline
      if (r.length != columns.length) {
        throw FormatException('HadeethEnc: row with ${r.length} fields');
      }
      final id = r[0].trim();
      if (id.isEmpty || !seen.add(id)) {
        throw FormatException('HadeethEnc: missing or repeated id "$id"');
      }
      String? f(int i) => nonEmpty(r[i]);
      rows.add(
        HadithImportRow(
          Hadith(
            key: '$collectionId:$id',
            collectionId: collectionId,
            number: id,
            titleArabic: f(1),
            title: f(2),
            textArabic: f(3),
            textEnglish: f(4),
            explanationArabic: f(5),
            explanation: f(6),
            benefitsArabic: f(7),
            benefits: f(8),
            gradeArabic: f(9),
            takhrijArabic: f(10),
            grade: f(11),
            takhrij: f(12),
            link: f(14),
          ),
          rows.length,
        ),
      );
    }
    return HadithImport(
      collectionId: collectionId,
      title: title,
      language: language,
      version: version,
      hadiths: rows,
    );
  }
}
