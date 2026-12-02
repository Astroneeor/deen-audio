import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/features/hadith/data/csv_reader.dart';
import 'package:deen_audio/features/hadith/data/fawaz_edition_parser.dart';
import 'package:deen_audio/features/hadith/data/hadeethenc_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('readCsv', () {
    test('quoted fields keep commas, quotes and line breaks', () {
      final rows = readCsv('a,"b, ""c""","x\r\ny"\n1,2,3\n');
      expect(rows, [
        ['a', 'b, "c"', 'x\r\ny'],
        ['1', '2', '3'],
      ]);
    });

    test('CRLF records, empty fields and a BOM', () {
      expect(readCsv('﻿a,,c\r\n,,\r\n'), [
        ['a', '', 'c'],
        ['', '', ''],
      ]);
    });

    test('an unterminated quote is an error', () {
      expect(() => readCsv('"abc'), throwsFormatException);
    });
  });

  group('HadeethEncParser', () {
    final csv = File('test/fixtures/hadeethenc_sample.csv').readAsStringSync();
    final expected =
        (jsonDecode(
                  File(
                    'test/fixtures/hadeethenc_sample.expected.json',
                  ).readAsStringSync(),
                )
                as List)
            .cast<Map<String, dynamic>>();

    test('reads the version from the comment block', () {
      expect(HadeethEncParser.versionOf(csv), '1.25.0');
    });

    test('every text is imported exactly as published', () {
      final data = HadeethEncParser.parse(
        csv,
        collectionId: 'hadeethenc-en',
        title: 'HadeethEnc',
      );
      expect(data.version, '1.25.0');
      expect(data.hadiths, hasLength(expected.length));
      for (final (i, row) in data.hadiths.indexed) {
        final e = expected[i];
        final h = row.hadith;
        String? v(String k) => (e[k] as String).isEmpty ? null : e[k];
        expect(h.key, 'hadeethenc-en:${e['id']}');
        expect(h.number, e['id']);
        expect(h.titleArabic, v('title_ar'));
        expect(h.title, v('title'));
        expect(h.textArabic, v('hadith_text_ar'));
        expect(h.textEnglish, v('hadith_text'));
        expect(h.explanationArabic, v('explanation_ar'));
        expect(h.explanation, v('explanation'));
        expect(h.benefitsArabic, v('benefits_ar'));
        expect(h.benefits, v('benefits'));
        expect(h.gradeArabic, v('grade_ar'));
        expect(h.takhrijArabic, v('takhrij_ar'));
        expect(h.grade, v('grade'));
        expect(h.takhrij, v('takhrij'));
        expect(h.link, v('link'));
        expect(row.sortOrder, i);
      }
      // Line breaks inside a field survive (CRLF included).
      expect(data.hadiths.first.hadith.benefits, contains('\r\n'));
    });

    test('folds Arabic for the search index', () {
      final data = HadeethEncParser.parse(csv, collectionId: 'c', title: 't');
      final first = data.hadiths.first;
      expect(first.searchArabic, isNot(contains('َ'))); // no fatha
      expect(first.searchEnglish, contains(first.hadith.title!));
    });

    test('rejects a file that is not the HadeethEnc export', () {
      expect(
        () => HadeethEncParser.parse('a,b\n1,2\n', collectionId: 'c', title: 't'),
        throwsFormatException,
      );
    });
  });

  group('FawazEditionParser', () {
    const json = '''
{"metadata": {"name": "Forty Hadith of an-Nawawi",
  "sections": {"0": "", "1": "Forty Hadith of an-Nawawi"}},
 "hadiths": [
  {"hadithnumber": 1, "arabicnumber": 1, "text": "إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ",
   "grades": [{"name": "Al-Albani", "grade": "Sahih"}],
   "reference": {"book": 1, "hadith": 1}},
  {"hadithnumber": 2, "arabicnumber": 2, "text": "",
   "grades": [], "reference": {"book": 1, "hadith": 2}},
  {"hadithnumber": 3.5, "arabicnumber": 3, "text": "بُنِيَ الْإِسْلَامُ",
   "grades": [], "reference": {"book": 1, "hadith": 3}}
 ]}''';

    test('imports Arabic text, scholars\' grades and sections', () {
      final data = FawazEditionParser.parse(
        json,
        collectionId: 'ara-nawawi',
        title: 'Forty Hadith of an-Nawawi',
        version: 'df57907',
      );
      expect(data.language, 'ar');
      expect(data.hadiths.map((r) => r.hadith.key), [
        'ara-nawawi:1',
        'ara-nawawi:3.5',
      ]);
      final first = data.hadiths.first.hadith;
      expect(first.textArabic, 'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ');
      expect(first.grades.single.scholar, 'Al-Albani');
      expect(first.grades.single.grade, 'Sahih');
      expect(data.categories.single.title, 'Forty Hadith of an-Nawawi');
      expect(data.categories.single.hadithCount, 2);
      expect(data.links, hasLength(2));
    });

    test('rejects a file without hadiths', () {
      expect(
        () => FawazEditionParser.parse(
          '{"metadata": {}}',
          collectionId: 'c',
          title: 't',
          version: 'v',
        ),
        throwsFormatException,
      );
    });
  });
}
