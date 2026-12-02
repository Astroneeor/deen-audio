import 'dart:convert';

/// A scholar's grade of a hadith (Arabic editions list several).
class HadithGrade {
  const HadithGrade(this.scholar, this.grade);

  final String scholar;
  final String grade;

  static List<HadithGrade> decodeAll(String? json) {
    if (json == null || json.isEmpty) return const [];
    return [
      for (final g in jsonDecode(json) as List)
        HadithGrade(
          (g as Map<String, dynamic>)['name'] as String? ?? '',
          g['grade'] as String? ?? '',
        ),
    ];
  }

  static String? encodeAll(List<HadithGrade> grades) => grades.isEmpty
      ? null
      : jsonEncode([
          for (final g in grades) {'name': g.scholar, 'grade': g.grade},
        ]);
}

/// One hadith, with every field its source publishes (null when absent).
/// Texts are exactly as the source published them.
class Hadith {
  const Hadith({
    required this.key,
    required this.collectionId,
    required this.number,
    this.sectionId,
    this.title,
    this.titleArabic,
    this.textArabic,
    this.textEnglish,
    this.explanation,
    this.explanationArabic,
    this.benefits,
    this.benefitsArabic,
    this.grade,
    this.gradeArabic,
    this.grades = const [],
    this.takhrij,
    this.takhrijArabic,
    this.link,
  });

  /// `<collection id>:<number>`; stable across re-imports.
  final String key;
  final String collectionId;
  final String number;
  final int? sectionId;
  final String? title;
  final String? titleArabic;
  final String? textArabic;
  final String? textEnglish;
  final String? explanation;
  final String? explanationArabic;
  final String? benefits;
  final String? benefitsArabic;
  final String? grade;
  final String? gradeArabic;

  /// Grades by named scholars (Arabic editions).
  final List<HadithGrade> grades;
  final String? takhrij;
  final String? takhrijArabic;
  final String? link;

  /// Benefits as separate lines (blank lines dropped).
  List<String> get benefitLines => _lines(benefits);
  List<String> get benefitLinesArabic => _lines(benefitsArabic);

  static List<String> _lines(String? s) => s == null
      ? const []
      : [
          for (final l in s.split(RegExp(r'\r?\n')))
            if (l.trim().isNotEmpty) l,
        ];
}

/// A hadith collection the user has downloaded.
class HadithCollection {
  const HadithCollection({
    required this.id,
    required this.title,
    required this.language,
    this.titleArabic,
    this.hadithCount = 0,
  });

  final String id;
  final String title;
  final String? titleArabic;
  final String language;
  final int hadithCount;
}

/// A topic category or a book section.
class HadithCategory {
  const HadithCategory({
    required this.collectionId,
    required this.id,
    required this.title,
    this.parentId,
    this.hadithCount = 0,
    this.hasChildren = false,
  });

  final String collectionId;
  final int id;
  final int? parentId;
  final String title;
  final int hadithCount;
  final bool hasChildren;
}

/// A short listing of a hadith (lists and search results).
class HadithSummary {
  const HadithSummary({
    required this.key,
    required this.collectionId,
    required this.number,
    this.title,
    this.titleArabic,
    this.textArabic,
    this.textEnglish,
    this.collectionTitle,
  });

  final String key;
  final String collectionId;
  final String number;
  final String? title;
  final String? titleArabic;
  final String? textArabic;
  final String? textEnglish;
  final String? collectionTitle;

  /// What a list row shows as its heading.
  String get heading =>
      title ?? textEnglish ?? titleArabic ?? textArabic ?? 'Hadith $number';
}
