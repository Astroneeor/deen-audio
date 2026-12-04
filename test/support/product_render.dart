// Overrides for the states the product round added, to pass as `extra` to
// renderApp / pumpPhone (a later override of the same provider wins over
// the harness's own): no prayer city yet, a small city list to search, a
// newer version on offer, the first recitation failing to connect, and a
// signed-out account in a build with its own sync server.
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/features/account/data/account_state.dart';
import 'package:deen_audio/features/account/providers/account_providers.dart';
import 'package:deen_audio/features/home/providers/home_providers.dart';
import 'package:deen_audio/features/prayer/data/city_index.dart';
import 'package:deen_audio/features/prayer/providers/city_providers.dart';
import 'package:deen_audio/features/settings/providers/settings_providers.dart';
import 'package:deen_audio/features/updates/providers/update_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'empty_settings_repository.dart';
import 'preview_account.dart';

/// Cities with short and long names, in the bundled list's format.
const _cities =
    '@CA\tCanada\n@IN\tIndia\n@US\tUnited States\n'
    'Calgary\t\t\tCA\t51.05\t-114.09\n'
    'Thiruvananthapuram\t\tKerala\tIN\t8.49\t76.95\n'
    'Portland\t\tOregon\tUS\t45.52\t-122.68\n'
    'Portland\t\tMaine\tUS\t43.66\t-70.26\n'
    'Port Saint Lucie\t\tFlorida\tUS\t27.29\t-80.35\n';

/// The web app on a phone: no keyboard, the browser can say where it is.
final renderWebPhone = <Override>[
  platformCapabilitiesProvider.overrideWithValue(
    const PlatformCapabilities.web(keyboard: false, volume: false),
  ),
];

/// The offline city list, small and already parsed.
final renderCities = <Override>[
  cityIndexProvider.overrideWith((ref) async => CityIndex.parse(_cities)),
];

/// A first launch: no prayer location has been chosen.
final renderNoCity = <Override>[
  ...renderCities,
  locationSettingsProvider.overrideWith(
    (ref) => LocationNotifier(EmptySettingsRepository()),
  ),
];

class _Updates extends UpdateController {
  _Updates(String version) : super(null) {
    state = UpdateState(supported: true, enabled: true, available: version);
  }
}

/// A desktop build with the update check on and [version] published.
List<Override> renderUpdate([String version = '0.2.0']) => [
  updateControllerProvider.overrideWith((ref) => _Updates(version)),
];

/// The first recitation could not be reached (the device is offline).
final renderStreamTrouble = <Override>[
  homeStreamTroubleProvider.overrideWithValue(true),
];

/// Signed out in a build that has its own sync server: "Sign in" and the
/// "Advanced: use my own server" line.
final renderSignedOut = <Override>[
  builtInSyncServerProvider.overrideWithValue(
    const SyncServerConfig(url: 'https://sync.example.org', anonKey: 'anon'),
  ),
  accountControllerProvider.overrideWith(
    (ref) => PreviewAccountController(
      const AccountState(
        phase: AccountPhase.signedOut,
        serverUrl: 'https://sync.example.org',
      ),
    ),
  ),
];

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls to [finder] and taps it.
Future<void> tapInView(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await _frames(tester);
  await tester.tap(finder.first);
  await _frames(tester);
}

/// Types [text] into the city search field.
Future<void> searchCity(WidgetTester tester, String text) async {
  final field = find.widgetWithText(TextField, 'Search for your city');
  await tester.ensureVisible(field.first);
  await _frames(tester);
  await tester.enterText(field.first, text);
  await _frames(tester);
  expect(find.textContaining('Port'), findsWidgets);
}

/// Opens Settings, About, "Sources & licences".
Future<void> openSources(WidgetTester tester) =>
    tapInView(tester, find.text('Sources & licences'));

/// Opens the "Advanced: use my own server" line of the Account tile.
Future<void> openAdvancedServer(WidgetTester tester) async {
  await tapInView(tester, find.text('Advanced: use my own server'));
  expect(
    find.textContaining(RegExp(r'^(Set up|Change) server$')),
    findsWidgets,
  );
}
