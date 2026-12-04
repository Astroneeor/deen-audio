import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/config/content_flags.dart';

/// One dhikr of Hisn al-Muslim: its Arabic text exactly as published and how
/// many times to say it. English and transliteration only when the
/// `DEEN_ADHKAR_ENGLISH` flag is on and their (unbundled) file is present.
class Dhikr {
  final int id;
  final String arabic;
  final int count;
  final String? translation;
  final String? transliteration;

  const Dhikr({
    required this.id,
    required this.arabic,
    required this.count,
    this.translation,
    this.transliteration,
  });
}

/// One chapter (bab) of Hisn al-Muslim.
class AdhkarChapter {
  final int id;
  final String title;
  final List<Dhikr> items;

  const AdhkarChapter({
    required this.id,
    required this.title,
    required this.items,
  });
}

/// The whole of Hisn al-Muslim, chapters in the book's order.
class HisnBook {
  final List<AdhkarChapter> chapters;
  const HisnBook(this.chapters);

  /// Chapters shown first: morning and evening, after salah, sleep, waking,
  /// travel, worry and grief.
  static const featuredIds = [morningEveningId, 25, 28, 1, 96, 34];

  /// The morning and evening adhkar chapter (Home's "today's adhkar").
  static const morningEveningId = 27;

  /// The app's own English names for the daily sets, shown beside the
  /// Arabic chapter title and matched by the chapter search. Interface
  /// labels only: the book's English translation is not bundled.
  static const uiLabels = {morningEveningId: 'Morning and evening'};

  /// Whether [chapter] matches what was typed in the chapter search:
  /// [arabicQuery] (already folded for Arabic search) against its folded
  /// title, or the typed text against its English label.
  static bool matches(
    AdhkarChapter chapter, {
    required String foldedTitle,
    required String arabicQuery,
    required String typed,
  }) {
    if (arabicQuery.isNotEmpty && foldedTitle.contains(arabicQuery)) {
      return true;
    }
    final label = uiLabels[chapter.id]?.toLowerCase();
    final latin = typed.trim().toLowerCase();
    return label != null && latin.isNotEmpty && label.contains(latin);
  }

  AdhkarChapter? chapter(int id) =>
      chapters.where((c) => c.id == id).firstOrNull;

  List<AdhkarChapter> get featured => [
    for (final id in featuredIds) ?chapter(id),
  ];

  /// Parses the bundled Arabic asset and, optionally, the English one
  /// (`{chapters:[{id, items:[{id, translation, transliteration}]}]}`).
  static HisnBook parse(String arabicJson, {String? englishJson}) {
    final english = <int, Map<String, dynamic>>{};
    if (englishJson != null) {
      final root = jsonDecode(englishJson) as Map<String, dynamic>;
      for (final c in (root['chapters'] as List).cast<Map<String, dynamic>>()) {
        for (final i in (c['items'] as List).cast<Map<String, dynamic>>()) {
          english[(i['id'] as num).toInt()] = i;
        }
      }
    }
    String? text(Map<String, dynamic>? m, String key) {
      final v = m?[key];
      return v is String && v.trim().isNotEmpty ? v : null;
    }

    final root = jsonDecode(arabicJson) as Map<String, dynamic>;
    return HisnBook([
      for (final c in (root['chapters'] as List).cast<Map<String, dynamic>>())
        AdhkarChapter(
          id: (c['id'] as num).toInt(),
          title: c['title'] as String,
          items: [
            for (final i in (c['items'] as List).cast<Map<String, dynamic>>())
              Dhikr(
                id: (i['id'] as num).toInt(),
                arabic: i['arabic'] as String,
                count: (i['repeat'] as num?)?.toInt() ?? 1,
                translation: text(english[i['id']], 'translation'),
                transliteration: text(english[i['id']], 'transliteration'),
              ),
          ],
        ),
    ]);
  }
}

/// Loads Hisn al-Muslim from the bundled asset (built by
/// `tools/content_pipeline/build_hisn_muslim.dart`).
class AdhkarRepository {
  AdhkarRepository({AssetBundle? bundle, this.includeEnglish = false})
    : _bundle = bundle ?? rootBundle;

  static const arabicAsset = 'assets/adhkar/hisn_muslim_ar.json';
  static const manifestAsset = 'assets/adhkar/hisn_muslim_manifest.json';

  /// Not bundled: English awaits permission ([ContentFlags.adhkarEnglish]).
  static const englishAsset = 'assets/adhkar/hisn_muslim_en.json';

  final AssetBundle _bundle;
  final bool includeEnglish;

  Future<HisnBook> load() async {
    final arabic = await _bundle.loadString(arabicAsset);
    String? english;
    if (includeEnglish) {
      try {
        english = await _bundle.loadString(englishAsset);
      } catch (_) {
        english = null; // flag on but file absent: Arabic only
      }
    }
    return HisnBook.parse(arabic, englishJson: english);
  }
}
