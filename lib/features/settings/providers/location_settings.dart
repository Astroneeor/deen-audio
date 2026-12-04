import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/settings_repository.dart';
import '../../../core/providers/foundation_providers.dart';

/// Settings key in the database `settings` table.
const _locationKey = 'prayer.location';

/// Supported prayer-time calculation methods: persisted id → display name.
/// The single source of truth for the settings dropdown, for validating the
/// saved file, and for the prayer feature's mapping to adhan parameters.
const prayerCalculationMethods = <String, String>{
  'muslimWorldLeague': 'Muslim World League',
  'northAmerica': 'North America (ISNA)',
  'egyptian': 'Egyptian General Authority',
  'karachi': 'University of Islamic Sciences, Karachi',
  'ummAlQura': 'Umm al-Qura (Makkah)',
  'kuwait': 'Kuwait',
  'qatar': 'Qatar',
  'singapore': 'Singapore',
  'turkey': 'Turkey',
};

/// Persisted location and calculation method for prayer times.
class LocationSettings {
  static const defaultMethod = 'muslimWorldLeague';

  final double? latitude;
  final double? longitude;
  final String calculationMethod;

  /// The city the coordinates were picked as ("Calgary, Canada"); null when
  /// they were typed in.
  final String? placeName;

  /// Whether the user picked [calculationMethod] themselves. Until then a
  /// chosen city may suggest its country's usual method.
  final bool methodChosen;

  const LocationSettings({
    this.latitude,
    this.longitude,
    this.calculationMethod = defaultMethod,
    this.placeName,
    this.methodChosen = false,
  });

  bool get hasLocation => latitude != null && longitude != null;

  /// Display name of [calculationMethod].
  String get methodName => prayerCalculationMethods[calculationMethod]!;

  /// The place for display: the city's name, else the coordinates with
  /// hemispheres ("51.05° N, 114.07° W"); null when no location is set.
  String? get placeLabel {
    if (!hasLocation) return null;
    if (placeName != null) return placeName;
    String part(double v, String pos, String neg) =>
        '${v.abs().toStringAsFixed(2)}° ${v < 0 ? neg : pos}';
    return '${part(latitude!, 'N', 'S')}, ${part(longitude!, 'E', 'W')}';
  }

  /// Whether [lat] / [lng] are real coordinates in degrees.
  static bool isValidCoordinates(double? lat, double? lng) =>
      lat != null &&
      lng != null &&
      lat.isFinite &&
      lng.isFinite &&
      lat.abs() <= 90 &&
      lng.abs() <= 180;

  /// Parses what the user typed into the latitude / longitude fields.
  /// Returns null unless both are valid.
  static ({double latitude, double longitude})? parseCoordinates(
    String latText,
    String lngText,
  ) {
    final lat = double.tryParse(latText.trim());
    final lng = double.tryParse(lngText.trim());
    if (!isValidCoordinates(lat, lng)) return null;
    return (latitude: lat!, longitude: lng!);
  }

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'calculationMethod': calculationMethod,
    'placeName': ?placeName,
    if (methodChosen) 'methodChosen': true,
  };

  /// Tolerant of hand-edited or damaged files: anything that is not a valid
  /// coordinate pair / known method falls back to "not set" / the default.
  /// A file from before [methodChosen] existed counts as chosen once it has
  /// a location, since its method came from the Settings dropdown.
  factory LocationSettings.fromJson(Map<String, dynamic> m) {
    final lat = m['latitude'];
    final lng = m['longitude'];
    final latitude = lat is num ? lat.toDouble() : null;
    final longitude = lng is num ? lng.toDouble() : null;
    final valid = isValidCoordinates(latitude, longitude);
    final method = m['calculationMethod'];
    final place = m['placeName'];
    final chosen = m['methodChosen'];
    return LocationSettings(
      latitude: valid ? latitude : null,
      longitude: valid ? longitude : null,
      calculationMethod: prayerCalculationMethods.containsKey(method)
          ? method as String
          : defaultMethod,
      placeName: valid && place is String && place.trim().isNotEmpty
          ? place
          : null,
      methodChosen: chosen is bool ? chosen : valid,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationSettings> {
  final SettingsRepository _repo;

  /// Set once the user changes the value; a still-running initial load must
  /// then not overwrite it with the older value from disk.
  bool _changed = false;

  /// Completes when the saved settings have been read (or found missing).
  late final Future<void> loaded;

  LocationNotifier(this._repo) : super(const LocationSettings()) {
    loaded = _load();
  }

  /// Saves the coordinates, with [place] when they are a city's (typed
  /// coordinates have no name). [suggestedMethod] is taken only while the
  /// user has not chosen a method themselves.
  Future<void> setLocation(
    double lat,
    double lng, {
    String? place,
    String? suggestedMethod,
  }) {
    final suggest =
        !state.methodChosen &&
        prayerCalculationMethods.containsKey(suggestedMethod);
    state = LocationSettings(
      latitude: lat,
      longitude: lng,
      calculationMethod: suggest ? suggestedMethod! : state.calculationMethod,
      placeName: place,
      methodChosen: state.methodChosen,
    );
    return _save();
  }

  Future<void> setMethod(String method) {
    state = LocationSettings(
      latitude: state.latitude,
      longitude: state.longitude,
      calculationMethod: method,
      placeName: state.placeName,
      methodChosen: true,
    );
    return _save();
  }

  Future<void> _load() async {
    Object? raw;
    try {
      raw = await _repo.read(_locationKey);
    } catch (_) {
      return; // a failed read is like a missing value
    }
    if (!mounted || _changed) return;
    // Anything that is not a map is damaged: keep the defaults.
    if (raw is Map<String, dynamic>) state = LocationSettings.fromJson(raw);
  }

  /// Persistence is best-effort: a failed write keeps the in-memory state.
  Future<void> _save() {
    _changed = true;
    return _repo.write(_locationKey, state.toJson()).catchError((Object _) {});
  }
}

/// Prayer location + calculation method — persisted across restarts.
final locationSettingsProvider =
    StateNotifierProvider<LocationNotifier, LocationSettings>(
      (ref) => LocationNotifier(ref.watch(settingsRepositoryProvider)),
    );
