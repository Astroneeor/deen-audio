import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:deen_audio/features/adhkar/data/adhkar_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// The bundled Hisn al-Muslim must be complete and unaltered: these checks
/// tie the asset to the manifest the pipeline wrote from hisnmuslim.com.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HisnBook book;
  setUpAll(() async => book = await AdhkarRepository().load());

  test('all 132 chapters, in order, with 267 adhkar', () {
    expect(book.chapters.map((c) => c.id), List.generate(132, (i) => i + 1));
    expect(book.chapters.fold<int>(0, (n, c) => n + c.items.length), 267);
    expect(book.chapter(27)!.title, 'أذكار الصباح والمساء');
    expect(book.chapter(27)!.items, hasLength(24));
  });

  test('the asset matches the manifest sha256 (unaltered since built)', () {
    final manifest =
        jsonDecode(File(AdhkarRepository.manifestAsset).readAsStringSync())
            as Map<String, dynamic>;
    final file = (manifest['files'] as List).single as Map<String, dynamic>;
    expect(file['path'], AdhkarRepository.arabicAsset);
    final bytes = File(AdhkarRepository.arabicAsset).readAsBytesSync();
    expect(sha256.convert(bytes).toString(), file['sha256']);
    expect(manifest['notice'], 'وقف لله تعالى');
    expect(manifest['chapters'], 132);
    expect(manifest['repairs'], isNotEmpty, reason: 'en/126.json repair log');
  });

  test('every dhikr has Arabic text, a unique id and a count', () {
    final ids = <int>{};
    final arabic = RegExp(r'[ء-ي]');
    for (final c in book.chapters) {
      for (final d in c.items) {
        expect(ids.add(d.id), isTrue, reason: 'duplicate id ${d.id}');
        expect(arabic.hasMatch(d.arabic), isTrue, reason: 'id ${d.id}');
        expect(d.count, greaterThanOrEqualTo(1), reason: 'id ${d.id}');
      }
    }
  });

  test('no English is bundled while permission is pending', () {
    expect(File(AdhkarRepository.englishAsset).existsSync(), isFalse);
    expect(
      book.chapters.expand((c) => c.items).where((d) => d.translation != null),
      isEmpty,
    );
  });

  test('the featured chapters exist', () {
    expect(book.featured, hasLength(HisnBook.featuredIds.length));
  });
}
