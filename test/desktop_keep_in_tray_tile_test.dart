import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/desktop/desktop_providers.dart';
import 'package:deen_audio/core/desktop/desktop_startup.dart';
import 'package:deen_audio/core/providers/foundation_providers.dart';
import 'package:deen_audio/features/settings/ui/keep_in_tray_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = testDatabase());
  tearDown(() => db.close());

  Future<ProviderContainer> pump(WidgetTester tester,
      {bool? trayAvailable}) async {
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    container.read(trayAvailableProvider.notifier).state = trayAvailable;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: KeepInTrayTile())),
    ));
    return container;
  }

  testWidgets('on by default; tapping the row turns it off and saves it',
      (tester) async {
    final container = await pump(tester, trayAvailable: true);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.textContaining('athan'), findsOneWidget);

    await tester.tap(find.text('Keep running in tray'));
    await tester.pump();
    expect(container.read(keepInTrayProvider), isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    final saved = await tester.runAsync(
        () => DeviceSettingsRepository(db).read(keepInTrayKey));
    expect(saved, 'false');
  });

  testWidgets('explains when this desktop has no tray', (tester) async {
    await pump(tester, trayAvailable: false);
    expect(find.textContaining('No system tray'), findsOneWidget);
  });
}
