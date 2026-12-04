import 'dart:math' as math;

/// One city of the bundled offline list (GeoNames, CC BY 4.0).
class City {
  const City({
    required this.name,
    required this.searchName,
    required this.region,
    required this.countryCode,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  final String name;

  /// [name] in lower-case ASCII, for matching what is typed.
  final String searchName;

  /// State or province, only where two cities of one country share a name.
  final String region;
  final String countryCode;
  final String country;
  final double latitude;
  final double longitude;

  /// "Calgary, Canada" or "Springfield, Illinois, United States".
  String get label => [name, if (region.isNotEmpty) region, country].join(', ');
}

/// The bundled city list, largest city first, with a search over it.
/// Built by `tools/build_cities.py` into `assets/geo/cities.tsv`.
class CityIndex {
  const CityIndex(this.cities);

  static const asset = 'assets/geo/cities.tsv';

  /// Everyday spellings that differ from the list's.
  static const _aliases = {'mecca': 'makkah', 'medina': 'madinah'};

  final List<City> cities;

  /// Parses the asset: `#` comments, `@code<TAB>country` lines, then
  /// `name<TAB>ascii<TAB>region<TAB>code<TAB>lat<TAB>lon`. Lines that do not
  /// fit are skipped.
  factory CityIndex.parse(String text) {
    final countries = <String, String>{};
    final cities = <City>[];
    for (final line in text.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final cols = line.split('\t');
      if (line.startsWith('@')) {
        if (cols.length == 2) countries[cols[0].substring(1)] = cols[1];
        continue;
      }
      if (cols.length != 6) continue;
      final lat = double.tryParse(cols[4]);
      final lon = double.tryParse(cols[5]);
      if (lat == null || lon == null) continue;
      cities.add(
        City(
          name: cols[0],
          searchName: (cols[1].isEmpty ? cols[0] : cols[1]).toLowerCase(),
          region: cols[2],
          countryCode: cols[3],
          country: countries[cols[3]] ?? cols[3],
          latitude: lat,
          longitude: lon,
        ),
      );
    }
    return CityIndex(cities);
  }

  /// Cities matching what was typed, best first: names starting with it
  /// (largest city first), then names containing it, then cities of a
  /// country so named. "city, country" narrows by country; a place after
  /// the comma that the list does not know (most states and provinces:
  /// "Houston, Texas") is ignored rather than hiding the city. At most
  /// [limit].
  List<City> search(String typed, {int limit = 8}) {
    final parts = typed.toLowerCase().split(',').map((p) => p.trim()).toList();
    final first = parts.first;
    final q = _aliases[first] ?? first;
    if (q.length < 2) return const [];
    final where = parts.length > 1 ? parts.last : '';
    final narrowed = _find(q, where, limit);
    if (narrowed.isNotEmpty || where.isEmpty) return narrowed;
    return _find(q, '', limit);
  }

  List<City> _find(String q, String where, int limit) {
    bool inPlace(City c) =>
        where.isEmpty ||
        c.country.toLowerCase().startsWith(where) ||
        c.region.toLowerCase().startsWith(where) ||
        c.countryCode.toLowerCase() == where;

    final starts = <City>[], contains = <City>[], byCountry = <City>[];
    for (final c in cities) {
      if (!inPlace(c)) continue;
      if (c.searchName.startsWith(q) || c.name.toLowerCase().startsWith(q)) {
        starts.add(c);
        if (starts.length >= limit) break;
      } else if (c.searchName.contains(q)) {
        contains.add(c);
      } else if (where.isEmpty && c.country.toLowerCase().startsWith(q)) {
        byCountry.add(c);
      }
    }
    return [...starts, ...contains, ...byCountry].take(limit).toList();
  }

  /// The listed city closest to the given point, if one is within
  /// [withinKm]; for naming a position the browser reported.
  City? nearest(double latitude, double longitude, {double withinKm = 60}) {
    City? best;
    var bestKm = withinKm;
    for (final c in cities) {
      final km = _km(latitude, longitude, c.latitude, c.longitude);
      if (km <= bestKm) {
        best = c;
        bestKm = km;
      }
    }
    return best;
  }

  static double _km(double lat1, double lon1, double lat2, double lon2) {
    const rad = math.pi / 180;
    final dLat = (lat2 - lat1) * rad;
    final dLon = (lon2 - lon1) * rad;
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1 * rad) *
            math.cos(lat2 * rad) *
            math.pow(math.sin(dLon / 2), 2);
    return 6371 * 2 * math.asin(math.min(1, math.sqrt(a)));
  }
}

/// The calculation method most mosques of a country follow, as an id of
/// `prayerCalculationMethods`; Muslim World League where none is listed.
/// A suggestion only: the user's own choice is never replaced by it.
String suggestedMethodFor(String countryCode) => switch (countryCode) {
  'US' || 'CA' => 'northAmerica',
  'EG' ||
  'SD' ||
  'LY' ||
  'DZ' ||
  'SY' ||
  'LB' ||
  'IQ' ||
  'JO' ||
  'PS' => 'egyptian',
  'PK' || 'IN' || 'BD' || 'AF' => 'karachi',
  'SA' || 'YE' || 'BH' || 'OM' || 'AE' => 'ummAlQura',
  'KW' => 'kuwait',
  'QA' => 'qatar',
  'SG' || 'MY' || 'ID' || 'BN' => 'singapore',
  'TR' => 'turkey',
  _ => 'muslimWorldLeague',
};
