import 'dart:io';

import 'package:deen_audio/features/prayer/data/city_index.dart';
import 'package:deen_audio/features/settings/providers/location_settings.dart';
import 'package:flutter_test/flutter_test.dart';

const _sample = '''
# comment
@CA\tCanada
@GB\tUnited Kingdom
@PL\tPoland
@SA\tSaudi Arabia
@US\tUnited States
London\t\t\tGB\t51.51\t-0.13
Calgary\t\t\tCA\t51.05\t-114.09
Makkah\t\t\tSA\t21.43\t39.83
Kraków\tKrakow\t\tPL\t50.06\t19.94
London\t\t\tCA\t42.98\t-81.23
Springfield\t\tMissouri\tUS\t37.22\t-93.3
Springfield\t\tIllinois\tUS\t39.8\t-89.64
New London\t\t\tUS\t41.36\t-72.1
broken line
''';

void main() {
  final index = CityIndex.parse(_sample);

  group('the city list', () {
    test('parses cities with their country, skipping what does not fit', () {
      expect(index.cities, hasLength(8));
      final calgary = index.cities[1];
      expect(calgary.label, 'Calgary, Canada');
      expect((calgary.latitude, calgary.longitude), (51.05, -114.09));
    });

    test('a region tells two cities of one country apart', () {
      expect(index.search('springf').map((c) => c.label), [
        'Springfield, Missouri, United States',
        'Springfield, Illinois, United States',
      ]);
    });

    test('names starting with what was typed come first, largest first', () {
      expect(index.search('lon').map((c) => c.label), [
        'London, United Kingdom',
        'London, Canada',
        'New London, United States',
      ]);
    });

    test('"city, country" narrows the matches', () {
      expect(index.search('london, can').single.label, 'London, Canada');
      expect(index.search('London, CA').single.label, 'London, Canada');
    });

    test('a state or province the list does not know hides nothing', () {
      // Regions are stored only for same-named cities of one country.
      expect(index.search('Calgary, Alberta').single.label, 'Calgary, Canada');
      expect(index.search('calgary, ab').single.name, 'Calgary');
      // A known region still narrows.
      expect(
        index.search('Springfield, Illinois').single.label,
        'Springfield, Illinois, United States',
      );
      // Still nothing when the city itself is unknown.
      expect(index.search('zzzz, Alberta'), isEmpty);
    });

    test('is found without accents, in any case, and by everyday names', () {
      expect(index.search('KRAKOW').single.name, 'Kraków');
      expect(index.search('kraków').single.name, 'Kraków');
      expect(index.search('Mecca').single.name, 'Makkah');
    });

    test('a country name lists its cities; one letter lists nothing', () {
      expect(index.search('poland').single.name, 'Kraków');
      expect(index.search('l'), isEmpty);
      expect(index.search('zzzz'), isEmpty);
    });

    test('names a position by the nearest listed city, if one is near', () {
      expect(index.nearest(51.0, -114.2)?.name, 'Calgary');
      expect(index.nearest(0, 0), isNull);
    });
  });

  group('the suggested calculation method', () {
    test('is always one the app knows', () {
      for (final code in [
        'US',
        'CA',
        'EG',
        'PK',
        'SA',
        'KW',
        'QA',
        'SG',
        'TR',
        'GB',
        '??',
      ]) {
        expect(
          prayerCalculationMethods.containsKey(suggestedMethodFor(code)),
          isTrue,
          reason: code,
        );
      }
      expect(suggestedMethodFor('CA'), 'northAmerica');
      expect(suggestedMethodFor('GB'), LocationSettings.defaultMethod);
    });
  });

  group('the bundled asset', () {
    final file = File(CityIndex.asset);

    test('finds cities typed with their state or province', () {
      final all = CityIndex.parse(file.readAsStringSync());
      expect(
        all.search('Houston, Texas').first.label,
        'Houston, United States',
      );
      expect(all.search('Calgary, Alberta').first.name, 'Calgary');
      expect(all.search('Portland, OR').first.name, 'Portland');
    });

    test('is small enough to ship and holds a few thousand cities', () {
      expect(file.lengthSync(), lessThan(300 * 1024));
      final all = CityIndex.parse(file.readAsStringSync());
      expect(all.cities.length, greaterThan(4000));
      // Every data line parsed: nothing silently dropped.
      final dataLines = file
          .readAsLinesSync()
          .where(
            (l) => l.isNotEmpty && !l.startsWith('#') && !l.startsWith('@'),
          )
          .length;
      expect(all.cities.length, dataLines);
      for (final c in all.cities) {
        expect(
          LocationSettings.isValidCoordinates(c.latitude, c.longitude),
          isTrue,
          reason: c.label,
        );
        expect(c.country, isNot(c.countryCode), reason: c.label);
      }
    });

    test('finds well-known cities, and credits GeoNames in its header', () {
      final all = CityIndex.parse(file.readAsStringSync());
      for (final name in [
        'Mecca',
        'Medina',
        'Calgary',
        'Jakarta',
        'Istanbul',
        'Lagos',
        'London',
      ]) {
        expect(all.search(name), isNotEmpty, reason: name);
      }
      expect(all.search('Mecca').first.country, 'Saudi Arabia');
      expect(file.readAsLinesSync().first, contains('GeoNames'));
    });
  });
}
