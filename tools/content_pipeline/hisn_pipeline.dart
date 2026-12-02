/// Pure steps of the Hisn al-Muslim pipeline (no I/O), shared by the CLI in
/// `build_hisn_muslim.dart` and its tests. Dart only, no Flutter.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

const hisnBase = 'https://www.hisnmuslim.com/api';
const hisnLicence =
    'Free to distribute, unaltered and complete (وقف لله تعالى). '
    'English text and audio: permission pending, not bundled.';
const hisnAttribution =
    'Hisn al-Muslim, Sa\'id ibn Ali ibn Wahf al-Qahtani; '
    'text from hisnmuslim.com';

/// A raw response decoded after the repairs it needed.
typedef Repaired = ({String json, List<String> repairs});

/// Prepares a hisnmuslim.com response for `jsonDecode`, describing each
/// change in `repairs`:
/// * drops the UTF-8 BOM every file starts with;
/// * closes a chapter-title key left unterminated at the end of its line
///   (en/126.json has `"What to say when you feel frightened: ` then a
///   newline and `[`): the key's text is kept as is and `":` added;
/// * escapes raw control characters inside strings (escaped, never removed,
///   so decoding gives the same text).
Repaired repairJson(String raw, {required String source}) {
  final repairs = <String>[];
  var s = raw;
  if (s.startsWith('﻿')) s = s.substring(1);
  final open = RegExp(r'^(\s*\{\s*"[^"\r\n]*)(\r?\n\s*\[)').firstMatch(s);
  if (open != null) {
    s = '${open[1]}":${open[2]}${s.substring(open.end)}';
    final key = open[1]!.substring(open[1]!.indexOf('"') + 1);
    repairs.add(
      '$source: closed the unterminated chapter-title key '
      '${jsonEncode(key)} (added `":` at the end of its line)',
    );
  }
  final out = StringBuffer();
  var inString = false, escaped = false;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (c == 0x5C) {
        escaped = true;
      } else if (c == 0x22) {
        inString = false;
      } else if (c < 0x20) {
        final hex = c.toRadixString(16).padLeft(4, '0');
        out.write('\\u$hex');
        repairs.add(
          '$source: escaped raw U+${hex.toUpperCase()} inside a '
          'string at offset $i',
        );
        continue;
      }
    } else if (c == 0x22) {
      inString = true;
    }
    out.writeCharCode(c);
  }
  return (json: out.toString(), repairs: repairs);
}

/// One chapter (bab) of the index: `{ID, TITLE, …}`.
typedef HisnChapterRef = ({int id, String title});

/// The chapters listed in an index (`{"<language>": [{ID, TITLE}]}`),
/// sorted by id (the API lists them out of order).
List<HisnChapterRef> parseIndex(String json) {
  final root = jsonDecode(json) as Map<String, dynamic>;
  if (root.length != 1) throw const FormatException('index: one key expected');
  final list = root.values.single as List;
  final refs = [
    for (final e in list.cast<Map<String, dynamic>>())
      (id: (e['ID'] as num).toInt(), title: e['TITLE'] as String),
  ]..sort((a, b) => a.id.compareTo(b.id));
  final ids = refs.map((r) => r.id).toSet();
  if (ids.length != refs.length) throw const FormatException('duplicate ids');
  return refs;
}

/// One dhikr of a chapter file, fields exactly as published.
typedef HisnItem = ({
  int id,
  String arabic,
  int repeat,
  String translation,
  String transliteration,
});

/// A chapter file: `{"<title>": [{ID, ARABIC_TEXT, …, REPEAT}]}`.
({String title, List<HisnItem> items}) parseChapter(String json) {
  final root = jsonDecode(json) as Map<String, dynamic>;
  if (root.length != 1)
    throw const FormatException('chapter: one key expected');
  final items = [
    for (final e in (root.values.single as List).cast<Map<String, dynamic>>())
      (
        id: (e['ID'] as num).toInt(),
        arabic: e['ARABIC_TEXT'] as String? ?? '',
        repeat: (e['REPEAT'] as num?)?.toInt() ?? 1,
        translation: e['TRANSLATED_TEXT'] as String? ?? '',
        transliteration: e['LANGUAGE_ARABIC_TRANSLATED_TEXT'] as String? ?? '',
      ),
  ];
  return (title: root.keys.single, items: items);
}

/// The bundled Arabic asset: every chapter in id order, Arabic unaltered.
Map<String, Object?> arabicAsset(
  List<HisnChapterRef> index,
  Map<int, List<HisnItem>> chapters,
) {
  final missing = index.where((c) => !chapters.containsKey(c.id)).toList();
  if (missing.isNotEmpty) {
    throw StateError('missing chapters: ${missing.map((c) => c.id)}');
  }
  return {
    'title': 'حصن المسلم',
    'source': 'https://www.hisnmuslim.com',
    'chapters': [
      for (final c in index)
        {
          'id': c.id,
          'title': c.title,
          'items': [
            for (final i in chapters[c.id]!)
              {'id': i.id, 'arabic': i.arabic, 'repeat': i.repeat},
          ],
        },
    ],
  };
}

/// The English and transliteration asset (only with `--include-english`).
Map<String, Object?> englishAsset(
  List<HisnChapterRef> index,
  Map<int, List<HisnItem>> chapters,
) => {
  'chapters': [
    for (final c in index)
      if (chapters[c.id] case final items?)
        {
          'id': c.id,
          'title': c.title,
          'items': [
            for (final i in items)
              {
                'id': i.id,
                'translation': i.translation,
                'transliteration': i.transliteration,
              },
          ],
        },
  ],
};

/// Pretty JSON with a trailing newline (stable bytes, stable sha256).
String encodeAsset(Object? value) =>
    '${const JsonEncoder.withIndent('  ').convert(value)}\n';

/// The manifest describing the generated files and where they came from.
Map<String, Object?> manifest({
  required Map<String, String> files,
  required List<String> sources,
  required DateTime retrieved,
  required List<String> repairs,
  required int chapters,
  required int items,
}) => {
  'name': 'Hisn al-Muslim (Arabic)',
  'attribution': hisnAttribution,
  'licence': hisnLicence,
  'notice': 'وقف لله تعالى',
  'retrieved': retrieved.toUtc().toIso8601String(),
  'chapters': chapters,
  'items': items,
  'files': [
    for (final MapEntry(:key, :value) in files.entries)
      {
        'path': key,
        'bytes': utf8.encode(value).length,
        'sha256': sha256.convert(utf8.encode(value)).toString(),
      },
  ],
  'sources': sources,
  'repairs': repairs,
};
