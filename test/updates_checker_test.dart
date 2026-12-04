import 'dart:convert';
import 'dart:io';

import 'package:deen_audio/core/config/app_info.dart';
import 'package:deen_audio/core/platform/platform_capabilities.dart';
import 'package:deen_audio/features/updates/data/update_checker.dart';
import 'package:deen_audio/features/updates/providers/update_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Store implements UpdateStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  test('the version shown is the one in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([0-9.]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(AppInfo.version, version);
  });

  test('compares versions by number, ignoring build and pre-release', () {
    expect(isNewerVersion('0.2.0', '0.1.9'), isTrue);
    expect(isNewerVersion('0.10.0', '0.9.0'), isTrue);
    expect(isNewerVersion('1.0', '0.9.9'), isTrue);
    expect(isNewerVersion('0.1.0', '0.1.0'), isFalse);
    expect(isNewerVersion('0.1.0+7', '0.1.0+1'), isFalse);
    expect(isNewerVersion('0.0.9', '0.1.0'), isFalse);
    expect(isNewerVersion('nightly', '0.1.0'), isFalse);
  });

  group('the daily check', () {
    late _Store store;
    late List<http.Request> requests;
    late DateTime now;
    var body = jsonEncode({'tag_name': 'v0.2.0'});
    var status = 200;

    UpdateChecker checker() => UpdateChecker(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(body, status);
      }),
      store: store,
      clock: () => now,
      current: '0.1.0',
    );

    setUp(() {
      store = _Store()..values[UpdateChecker.enabledKey] = 'true';
      requests = [];
      now = DateTime.utc(2026, 12, 4, 9);
      body = jsonEncode({'tag_name': 'v0.2.0'});
      status = 200;
    });

    test('is one GET to the releases API of the project', () async {
      expect(await checker().available(), '0.2.0');
      expect(requests, hasLength(1));
      expect(requests.single.method, 'GET');
      expect(
        requests.single.url.toString(),
        'https://api.github.com/repos/Astroneeor/deen-audio/releases/latest',
      );
    });

    test('asks at most once a day and remembers the answer', () async {
      expect(await checker().available(), '0.2.0');
      now = now.add(const Duration(hours: 23));
      expect(await checker().available(), '0.2.0');
      expect(requests, hasLength(1));
      now = now.add(const Duration(hours: 2));
      expect(await checker().available(), '0.2.0');
      expect(requests, hasLength(2));
    });

    test('says nothing when the release is not newer', () async {
      body = jsonEncode({'tag_name': 'v0.1.0'});
      expect(await checker().available(), isNull);
    });

    test('a failure is quiet and waits a day too', () async {
      status = 403; // rate limited
      expect(await checker().available(), isNull);
      expect(await checker().available(), isNull);
      expect(requests, hasLength(1));

      store.values.clear();
      body = 'not json';
      status = 200;
      expect(await checker().available(), isNull);
    });

    test('drafts and pre-releases are not offered', () async {
      body = jsonEncode({'tag_name': 'v0.2.0', 'prerelease': true});
      expect(await checker().available(), isNull);
    });

    test('is off until the user switches it on: nothing is sent', () async {
      store.values.clear(); // a first launch
      expect(await checker().enabled(), isFalse);
      expect(await checker().available(), isNull);
      expect(requests, isEmpty);
      expect(store.values, isEmpty);
    });

    test('switched off, it never asks', () async {
      await checker().setEnabled(false);
      expect(await checker().available(), isNull);
      expect(requests, isEmpty);
      await checker().setEnabled(true);
      expect(await checker().available(), '0.2.0');
    });

    test('a dismissed version stays hidden until a newer one', () async {
      await checker().dismiss('0.2.0');
      expect(await checker().available(), isNull);
      now = now.add(const Duration(days: 2));
      body = jsonEncode({'tag_name': 'v0.3.0'});
      expect(await checker().available(), '0.3.0');
    });
  });

  group('where it runs', () {
    test('never in the web app', () {
      final container = ProviderContainer(
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities.web(keyboard: true),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(updateCheckerProvider), isNull);
      expect(container.read(updateControllerProvider).supported, isFalse);
    });

    test('on a first launch the controller asks nothing', () async {
      var requests = 0;
      final container = ProviderContainer(
        overrides: [
          updateCheckerProvider.overrideWithValue(
            UpdateChecker(
              client: MockClient((_) async {
                requests++;
                return http.Response(jsonEncode({'tag_name': 'v9.0.0'}), 200);
              }),
              store: _Store(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final ctrl = container.read(updateControllerProvider.notifier);
      await ctrl.loaded;
      final state = container.read(updateControllerProvider);
      expect((state.supported, state.enabled), (true, false));
      expect(state.available, isNull);
      expect(requests, 0);

      await ctrl.setEnabled(true); // the user's own choice
      expect(requests, 1);
      expect(container.read(updateControllerProvider).available, '9.0.0');
    });

    test('the controller shows the answer and dismisses it', () async {
      final store = _Store()..values[UpdateChecker.enabledKey] = 'true';
      final container = ProviderContainer(
        overrides: [
          updateCheckerProvider.overrideWithValue(
            UpdateChecker(
              client: MockClient(
                (_) async =>
                    http.Response(jsonEncode({'tag_name': 'v9.0.0'}), 200),
              ),
              store: store,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final ctrl = container.read(updateControllerProvider.notifier);
      await ctrl.loaded;
      expect(container.read(updateControllerProvider).available, '9.0.0');

      await ctrl.dismiss();
      expect(container.read(updateControllerProvider).available, isNull);
      expect(store.values[UpdateChecker.dismissedKey], '9.0.0');

      await ctrl.setEnabled(false);
      expect(container.read(updateControllerProvider).enabled, isFalse);
      expect(store.values[UpdateChecker.enabledKey], 'false');
    });
  });
}
