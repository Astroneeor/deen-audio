import 'dart:convert';

import '../../../core/models/hadith.dart';
import 'hadith_import.dart';

/// Parses an Arabic edition of fawazahmed0/hadith-api (Unlicense), e.g.
/// `editions/ara-bukhari.min.json`:
///
/// `{metadata: {name, sections: {"1": title, …}, section_details: …},
///   hadiths: [{hadithnumber, arabicnumber, text, grades: [{name, grade}],
///   reference: {book, hadith}}]}`
///
/// Only the Arabic editions are used (the English ones are copies of
/// commercial translations). Sections become categories; the scholars'
/// grades are kept with their names. Entries without text are skipped.
/// With [searchJson] (the same collection's no-diacritics edition,
/// `ara-*1`), its text is what Arabic search indexes, matched by number.
class FawazEditionParser {
  FawazEditionParser._();

  /// hadithnumber → text of an edition (for the search edition).
  static Map<String, String> _texts(String json) {
    final root = jsonDecode(json);
    final list = root is Map<String, dynamic> ? root['hadiths'] : null;
    if (list is! List)
      throw const FormatException('Search edition: no hadiths');
    return {
      for (final raw in list)
        if (raw is Map<String, dynamic>)
          if ((_number(raw['hadithnumber']), nonEmpty(raw['text'] as String?))
              case (final n?, final t?))
            n: t,
    };
  }

  static HadithImport parse(
    String json, {
    required String collectionId,
    required String title,
    String? titleArabic,
    required String version,
    String? searchJson,
  }) {
    final search = searchJson == null
        ? const <String, String>{}
        : _texts(searchJson);
    final root = jsonDecode(json);
    if (root is! Map<String, dynamic>) {
      throw const FormatException('Edition root must be an object');
    }
    final meta = root['metadata'];
    final list = root['hadiths'];
    if (meta is! Map<String, dynamic> || list is! List) {
      throw const FormatException('Edition needs metadata and hadiths');
    }
    final sections = (meta['sections'] as Map<String, dynamic>?) ?? const {};
    final seen = <String>{};
    final rows = <HadithImportRow>[];
    final links = <(int, String)>[];
    final counts = <int, int>{};
    for (final raw in list) {
      if (raw is! Map<String, dynamic>) continue;
      final text = nonEmpty(raw['text'] as String?);
      final number = _number(raw['hadithnumber']);
      if (text == null || number == null || !seen.add(number)) continue;
      final ref = raw['reference'];
      final section = ref is Map ? (ref['book'] as num?)?.toInt() : null;
      final key = '$collectionId:$number';
      rows.add(
        HadithImportRow(
          Hadith(
            key: key,
            collectionId: collectionId,
            number: number,
            sectionId: section,
            textArabic: text,
            grades: [
              for (final g in (raw['grades'] as List?) ?? const [])
                if (g is Map)
                  HadithGrade('${g['name'] ?? ''}', '${g['grade'] ?? ''}'),
            ],
          ),
          rows.length,
          searchTextArabic: search[number],
        ),
      );
      if (section != null && section > 0) {
        links.add((section, key));
        counts.update(section, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final categories = <CategoryImport>[
      for (final e in sections.entries)
        if (int.tryParse(e.key) case final id?
            when id > 0 && '${e.value}'.trim().isNotEmpty)
          CategoryImport(
            id: id,
            title: '${e.value}',
            hadithCount: counts[id] ?? 0,
            sortOrder: id,
          ),
    ];
    return HadithImport(
      collectionId: collectionId,
      title: title,
      titleArabic: titleArabic,
      language: 'ar',
      version: version,
      hadiths: rows,
      categories: categories,
      links: links,
    );
  }

  /// `12` → "12", `12.5` → "12.5"; null if missing.
  static String? _number(Object? n) {
    if (n is! num) return null;
    return n == n.truncate() ? '${n.toInt()}' : '$n';
  }
}
