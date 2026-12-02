// Catalog parsing: the test fixture, validation errors, the bundled catalog.
import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/features/downloads/data/catalog.dart';
import 'package:deen_audio/features/downloads/data/catalog_loader.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture() =>
    File('test/fixtures/catalog_fixture.json').readAsStringSync();

/// The fixture with [edit] applied to its decoded JSON.
String editedFixture(void Function(Map<String, dynamic> json) edit) {
  final json = jsonDecode(fixture()) as Map<String, dynamic>;
  edit(json);
  return jsonEncode(json);
}

Map<String, dynamic> firstFile(Map<String, dynamic> json) =>
    ((json['packs'] as List).first['files'] as List).first
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the fixture parses into packs and files', () {
    final c = Catalog.parse(fixture());
    expect(c.packs.map((p) => p.id), ['test-reciter', 'test-scans']);

    final reciter = c.packs.first;
    expect(reciter.kind, PackKind.quranReciter);
    expect(reciter.subtitle, 'Murattal');
    expect(reciter.sourceName, 'Example Source');
    expect(reciter.sourceUrl, 'https://example.com/reciter');
    expect(reciter.licenceNote, 'Test data only.');
    final f = reciter.files.first;
    expect(f.id, 'test-reciter-001');
    expect(f.url, Uri.parse('https://example.com/audio/001.mp3'));
    expect(f.sizeBytes, 8);
    expect(f.surahNumber, 1);
    expect(f.fileName, '001.mp3');
    expect(reciter.files[1].checksumAlgo, 'sha256');

    final scans = c.packs.last;
    expect(scans.kind, PackKind.adhkarScans);
    expect(scans.licenceNote, isNull);
    expect(scans.files.first.surahNumber, isNull);

    expect(c.pack('test-scans'), same(scans));
    expect(c.file('test-reciter-001'), same(f));
    expect(c.packOfFile('test-scans-booklet'), same(scans));
    expect(c.file('missing'), isNull);
  });

  test('a duplicate file id throws FormatException', () {
    final json = editedFixture((j) {
      final packs = j['packs'] as List;
      (packs.last['files'] as List).first['id'] = 'test-reciter-001';
    });
    expect(() => Catalog.parse(json), throwsFormatException);
  });

  test('a duplicate pack id throws FormatException', () {
    final json = editedFixture((j) {
      final packs = j['packs'] as List;
      packs.last['id'] = 'test-reciter';
    });
    expect(() => Catalog.parse(json), throwsFormatException);
  });

  test('surah 115 in a quranReciter pack throws FormatException', () {
    final json = editedFixture((j) => firstFile(j)['surahNumber'] = 115);
    expect(() => Catalog.parse(json), throwsFormatException);
  });

  test('a quranReciter file without a surah number throws', () {
    final json = editedFixture((j) => firstFile(j).remove('surahNumber'));
    expect(() => Catalog.parse(json), throwsFormatException);
  });

  test('an ftp:// URL throws FormatException', () {
    final json = editedFixture(
      (j) => firstFile(j)['url'] = 'ftp://example.com/audio/001.mp3',
    );
    expect(() => Catalog.parse(json), throwsFormatException);
  });

  test('pack and file ids must be safe path segments', () {
    for (final bad in ['.', '..', '', 'a/b', r'a\b', 'a b', '../x']) {
      expect(
        () => Catalog.parse(
          editedFixture((j) => (j['packs'] as List).first['id'] = bad),
        ),
        throwsFormatException,
        reason: 'pack id "$bad"',
      );
      expect(
        () => Catalog.parse(editedFixture((j) => firstFile(j)['id'] = bad)),
        throwsFormatException,
        reason: 'file id "$bad"',
      );
    }
    expect(
      Catalog.parse(
        editedFixture((j) => (j['packs'] as List).first['id'] = 'A.b_c-9'),
      ).packs.first.id,
      'A.b_c-9',
    );
  });

  test('an unknown kind or a file name with a path throws', () {
    expect(
      () => Catalog.parse(
        editedFixture((j) => (j['packs'] as List).first['kind'] = 'x'),
      ),
      throwsFormatException,
    );
    expect(
      () => Catalog.parse(
        editedFixture((j) => firstFile(j)['fileName'] = '../001.mp3'),
      ),
      throwsFormatException,
    );
  });

  test('an imported pack needs version, attribution, format, one file', () {
    String hadithPack(Map<String, dynamic> extra) => editedFixture((j) {
      final pack = (j['packs'] as List).last as Map<String, dynamic>;
      pack['kind'] = 'hadithCollection';
      (pack['files'] as List).removeRange(1, (pack['files'] as List).length);
      pack.addAll(extra);
    });
    const ok = {
      'version': '1.0',
      'attribution': 'Source',
      'format': 'hadeethenc-csv',
    };
    final pack = Catalog.parse(hadithPack(ok)).packs.last;
    expect(pack.format, PackFormat.hadeethencCsv);
    expect(pack.version, '1.0');
    for (final missing in ok.keys) {
      expect(
        () => Catalog.parse(hadithPack({...ok}..remove(missing))),
        throwsFormatException,
        reason: missing,
      );
    }
    expect(
      () => Catalog.parse(hadithPack({...ok, 'format': 'zip'})),
      throwsFormatException,
    );
    expect(
      () => Catalog.parse(
        hadithPack({...ok, 'updateCheckUrl': 'https://example.com/check'}),
      ),
      throwsFormatException,
    );
  });

  test('only an Arabic edition pack may add a second (search) file', () {
    String pack(String format, int files) => editedFixture((j) {
      final pack = (j['packs'] as List).last as Map<String, dynamic>;
      final list = pack['files'] as List;
      final first = Map<String, dynamic>.of(list.first as Map<String, dynamic>);
      pack.addAll({
        'kind': 'hadithCollection',
        'version': '1',
        'attribution': 'Source',
        'format': format,
        'files': [
          for (var i = 0; i < files; i++)
            {...first, 'id': 'f$i', 'fileName': 'f$i.json'},
        ],
      });
    });
    expect(
      Catalog.parse(pack('fawaz-edition', 2)).packs.last.files,
      hasLength(2),
    );
    expect(
      () => Catalog.parse(pack('fawaz-edition', 3)),
      throwsFormatException,
    );
    expect(
      () => Catalog.parse(pack('hadeethenc-csv', 2)),
      throwsFormatException,
    );
  });

  group('bundled assets/catalog/catalog.json', () {
    late Catalog bundled;
    setUpAll(
      () => bundled = Catalog.parse(
        File('assets/catalog/catalog.json').readAsStringSync(),
      ),
    );

    test(
      'parses, holds reciter, hadith and one athan pack, all attributed',
      () {
        expect(bundled.packs, isNotEmpty);
        expect(
          bundled.packs.where((p) => p.kind == PackKind.athanAudio),
          hasLength(1),
        );
        expect(
          bundled.packs.where((p) => p.kind == PackKind.hadithCollection),
          isNotEmpty,
        );
        for (final p in bundled.packs) {
          expect(
            p.kind,
            isIn([
              PackKind.quranReciter,
              PackKind.hadithCollection,
              PackKind.athanAudio,
            ]),
            reason: p.id,
          );
          expect(p.sourceName, isNotEmpty);
          expect(Uri.parse(p.sourceUrl).isScheme('https'), isTrue);
          expect(p.licenceNote, isNotEmpty, reason: p.id);
        }
      },
    );

    test('hadith packs are versioned, credited and checksummed', () {
      final hadith = bundled.packs
          .where((p) => p.kind == PackKind.hadithCollection)
          .toList();
      expect(hadith.map((p) => p.id), contains('hadeethenc-en'));
      for (final p in hadith) {
        expect(p.version, isNotEmpty, reason: p.id);
        expect(p.attribution, isNotEmpty, reason: p.id);
        expect(p.format, isNotNull, reason: p.id);
        for (final f in p.files) {
          expect(f.checksumAlgo, 'sha256', reason: f.id);
          expect(f.url.isScheme('https'), isTrue, reason: f.id);
        }
      }
      final henc = bundled.pack('hadeethenc-en')!;
      expect(henc.updateCheckUrl, contains('{version}'));
      expect(henc.files.single.url.toString(), contains('v${henc.version}'));
    });

    test('the Arabic collections are pinned, with their search editions', () {
      const commit = 'df57907be35291c91ad6a6691180e22ca9920784';
      for (final name in [
        'bukhari',
        'muslim',
        'abudawud',
        'tirmidhi',
        'nasai',
        'ibnmajah',
        'malik',
        'nawawi',
        'qudsi',
      ]) {
        final p = bundled.pack('fawaz-ara-$name')!;
        expect(p.language, 'ar');
        expect(p.attribution, 'fawazahmed0/hadith-api (Unlicense)');
        expect(p.files.map((f) => f.url.path.split('/').last), [
          'ara-$name.min.json',
          'ara-${name}1.min.json',
        ]);
        for (final f in p.files) {
          expect(f.url.toString(), contains('@$commit/'), reason: f.id);
        }
      }
      expect(
        bundled.packs.where((p) => p.id.startsWith('fawaz-eng')),
        isEmpty,
        reason: 'English editions stay out',
      );
      expect(() => Catalog.merge(bundled, bundled), throwsFormatException);
    });

    test('every reciter pack has surahs 1..114 once each, all https', () {
      for (final p in bundled.packs.where(
        (p) => p.kind == PackKind.quranReciter,
      )) {
        expect(
          p.files.map((f) => f.surahNumber),
          List.generate(114, (i) => i + 1),
          reason: p.id,
        );
        for (final f in p.files) {
          expect(f.url.isScheme('https'), isTrue, reason: f.id);
          expect(f.sizeBytes, greaterThan(0), reason: f.id);
        }
      }
    });

    test('the athan pack is one CC0 https file from Wikimedia Commons', () {
      final athan = bundled.packs.singleWhere(
        (p) => p.kind == PackKind.athanAudio,
      );
      expect(athan.sourceName, 'Wikimedia Commons');
      expect(athan.licenceNote, contains('CC0'));
      expect(athan.files.single.url.isScheme('https'), isTrue);
      expect(athan.files.single.surahNumber, isNull);
    });

    test('AssetCatalogLoader loads the same catalog from the bundle', () async {
      final loaded = await const AssetCatalogLoader().load();
      expect(loaded.packs.map((p) => p.id), bundled.packs.map((p) => p.id));
    });
  });
}
