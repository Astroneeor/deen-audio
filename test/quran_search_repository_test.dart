// Quran search over the full seeded Quran (6236 ayahs, real assets).
import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/database/settings_repository.dart';
import 'package:deen_audio/core/models/ayah_search_hit.dart';
import 'package:deen_audio/core/sync/auth_session.dart';
import 'package:deen_audio/core/sync/sync_stamper.dart';
import 'package:deen_audio/features/quran/data/quran_repository.dart';
import 'package:deen_audio/features/quran/data/quran_search_repository.dart';
import 'package:deen_audio/features/quran/data/search_query.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late QuranRepository quran;
  late QuranSearchRepository search;

  setUpAll(() async {
    db = testDatabase();
    final stamper = SyncStamper(
      session: const LocalAuthSession(deviceId: 'device-1'),
    );
    quran = QuranRepository(
      db,
      stamper,
      SettingsRepository(db, stamper),
      DeviceSettingsRepository(db),
    );
    await quran.seed();
    search = QuranSearchRepository(db);
  });
  tearDownAll(() => db.close());

  Future<AyahSearchResults> find(String q) =>
      search.search(QuranSearchQuery.parse(q));

  List<String> refs(AyahSearchResults r) => [
    for (final h in r.hits) '${h.surahNumber}:${h.ayahNumber}',
  ];

  test('seeding fills the index with every ayah', () async {
    expect((await db.select(db.ayahSearch).get()).length, 6236);
    expect(await quran.isSeeded(), isTrue);
  });

  test('finds English words by prefix, case-insensitively', () async {
    final r = await find('Kursi');
    expect(r.hits, isNotEmpty);
    expect(refs(r), contains('2:255')); // Ayat al-Kursi
    final prefix = await find('patien');
    expect(prefix.hits.length, greaterThan(10));
  });

  test('every term must match', () async {
    final r = await find('Lord worlds');
    expect(refs(r), contains('1:2'));
    for (final h in r.hits) {
      final t = h.translation!.toLowerCase();
      expect(t.contains('lord') && t.contains('world'), isTrue);
    }
  });

  test('Arabic search ignores diacritics and spelling variants', () async {
    // Typed without tashkeel, with a plain alef: matches the Uthmani text.
    expect(refs(await find('الرحمن الرحيم')), contains('1:1'));
    expect(refs(await find('العالمين')), contains('1:2'));
    // Typed fully vowelled gives the same hits.
    final plain = refs(await find('الحمد'));
    expect(refs(await find('ٱلْحَمْدُ')), plain);
    // Taa marbuta written as haa.
    expect(refs(await find('رحمه')), refs(await find('رحمة')));
  });

  test('hits carry surah names and the untouched ayah text', () async {
    final hit = (await find(
      'العالمين',
    )).hits.firstWhere((h) => h.surahNumber == 1 && h.ayahNumber == 2);
    final ayah = (await quran.getAyahs(1))[1];
    expect(hit.arabicText, ayah.arabicText);
    expect(hit.translation, ayah.translation);
    expect(hit.surahEnglishName, 'Al-Faatiha');
    expect(hit.surahName, isNotEmpty);
  });

  test('no match and empty query give no hits', () async {
    expect((await find('zzqqxx')).hits, isEmpty);
    expect((await find('')).hits, isEmpty);
  });

  test('caps results and reports that more exist', () async {
    final r = await find('Allah');
    expect(r.hits.length, QuranSearchRepository.pageSize);
    expect(r.hasMore, isTrue);
  });

  test('query time on the full Quran stays under 50 ms', () async {
    const queries = [
      'mercy',
      'pa',
      'the',
      'Allah',
      'Lord of the worlds',
      'patience',
      'الله',
      'الر',
      'رحمة',
      'الذين امنوا',
      'يا ايها',
      'كتب',
    ];
    for (final q in queries) {
      await find(q); // warm up
    }
    final times = <String, double>{};
    for (final q in queries) {
      final sw = Stopwatch()..start();
      const runs = 10;
      for (var i = 0; i < runs; i++) {
        await find(q);
      }
      times[q] = sw.elapsedMicroseconds / runs / 1000;
    }
    final worst = times.values.reduce((a, b) => a > b ? a : b);
    final mean = times.values.reduce((a, b) => a + b) / times.length;
    // ignore: avoid_print
    print(
      'Quran search query time (ms): '
      '${times.map((k, v) => MapEntry(k, v.toStringAsFixed(2)))} '
      'mean ${mean.toStringAsFixed(2)}, worst ${worst.toStringAsFixed(2)}',
    );
    expect(worst, lessThan(50));
  });
}
