import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/platform_capabilities.dart';
import '../../settings/providers/location_settings.dart';
import '../data/city_index.dart';

/// Provides the bundled offline city list, parsed once on first use.
final cityIndexProvider = FutureProvider<CityIndex>(
  (ref) async => CityIndex.parse(await rootBundle.loadString(CityIndex.asset)),
);

/// Provides the cities matching what was typed (empty until the list has
/// loaded, or for fewer than two letters).
final citySearchProvider = Provider.family<List<City>, String>(
  (ref, typed) =>
      ref.watch(cityIndexProvider).valueOrNull?.search(typed) ?? const [],
);

/// What the prayer-location picker does; the UI only calls these.
class LocationActions {
  LocationActions(this._ref);

  final Ref _ref;

  LocationNotifier get _location =>
      _ref.read(locationSettingsProvider.notifier);

  /// Uses [city] for prayer times. Its country's usual calculation method
  /// is taken unless the user has already chosen one.
  Future<void> chooseCity(City city) => _location.setLocation(
    city.latitude,
    city.longitude,
    place: city.label,
    suggestedMethod: suggestedMethodFor(city.countryCode),
  );

  /// Asks the platform where the device is and uses that, named after the
  /// nearest listed city. False when no position was given (permission
  /// refused, no service).
  Future<bool> useDeviceLocation() async {
    final at = await _ref.read(deviceLocatorProvider)();
    if (at == null ||
        !LocationSettings.isValidCoordinates(at.latitude, at.longitude)) {
      return false;
    }
    City? near;
    try {
      near = (await _ref.read(
        cityIndexProvider.future,
      )).nearest(at.latitude, at.longitude);
    } catch (_) {
      near = null; // the list is only for the name
    }
    await _location.setLocation(
      // A city block is precise enough, and is all that is kept.
      double.parse(at.latitude.toStringAsFixed(2)),
      double.parse(at.longitude.toStringAsFixed(2)),
      place: near == null ? null : 'Near ${near.label}',
      suggestedMethod: near == null
          ? null
          : suggestedMethodFor(near.countryCode),
    );
    return true;
  }
}

/// Provides [LocationActions].
final locationActionsProvider = Provider<LocationActions>(
  (ref) => LocationActions(ref),
);
