import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../tools/content_pipeline/hisn_pipeline.dart';

void main() {
  group('repairJson', () {
    test('drops the BOM and leaves valid JSON alone', () {
      final r = repairJson('﻿{"a": "b"}', source: 'x');
      expect(jsonDecode(r.json), {'a': 'b'});
      expect(r.repairs, isEmpty);
    });

    test('closes the unterminated title key of en/126.json, logged', () {
      // The recorded shape of en/126.json (texts shortened).
      const raw =
          '﻿{\r\n\t"What to say when you feel frightened: \r\n\t[\r\n'
          '\t\t{\r\n\t\t\t"ID": 245,\r\n\t\t\t"ARABIC_TEXT": "((لاَ إِلَهَ '
          'إِلاَّ اللَّهُ!)).", \n\t\t\t"REPEAT": 1 \n\t\t}\r\n\t]\r\n}';
      final r = repairJson(raw, source: 'en/126.json');
      final chapter = parseChapter(r.json);
      expect(chapter.title, 'What to say when you feel frightened: ');
      expect(chapter.items.single.id, 245);
      expect(chapter.items.single.arabic, '((لاَ إِلَهَ إِلاَّ اللَّهُ!)).');
      expect(r.repairs.single, startsWith('en/126.json: closed'));
    });

    test('escapes raw control characters inside strings', () {
      final r = repairJson('{"a": "x\ty"}', source: 's');
      expect(jsonDecode(r.json), {'a': 'x\ty'});
      expect(r.repairs.single, contains('U+0009'));
    });
  });

  test('the index is sorted by id', () {
    final refs = parseIndex(
      '{"العربية": [{"ID": 27, "TITLE": "ب"}, {"ID": 1, "TITLE": "أ"}]}',
    );
    expect(refs.map((r) => r.id), [1, 27]);
  });

  test('the Arabic asset keeps text and order exactly', () {
    const arabic = '( الْحَمْدُ للَّهِ )';
    final chapter = parseChapter(
      '{"أذكار": [{"ID": 1, "ARABIC_TEXT": "$arabic", '
      '"TRANSLATED_TEXT": "", "REPEAT": 3}]}',
    );
    final asset = arabicAsset([(id: 1, title: 'أذكار')], {1: chapter.items});
    final item =
        ((asset['chapters'] as List).single as Map)['items'].single as Map;
    expect(item, {'id': 1, 'arabic': arabic, 'repeat': 3});
    expect(
      () => arabicAsset([(id: 2, title: 'x')], {}),
      throwsStateError,
      reason: 'a missing chapter fails the build',
    );
  });

  test('the manifest records sha256, licence and repairs', () {
    final m = manifest(
      files: {'a.json': 'abc'},
      sources: ['u'],
      retrieved: DateTime.utc(2026, 12, 1),
      repairs: ['r'],
      chapters: 1,
      items: 1,
    );
    final file = (m['files'] as List).single as Map;
    expect(
      file['sha256'],
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(m['notice'], 'وقف لله تعالى');
    expect(m['repairs'], ['r']);
  });
}
