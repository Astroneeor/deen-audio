import 'dart:ui';

import 'package:deen_audio/core/database/app_database.dart';
import 'package:deen_audio/core/database/device_settings_repository.dart';
import 'package:deen_audio/core/desktop/desktop_window.dart';
import 'package:deen_audio/core/desktop/window_geometry.dart';
import 'package:deen_audio/core/desktop/window_state_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_desktop_window.dart';
import 'support/test_database.dart';

const _laptop = ScreenArea(
  key: 'eDP-1|1920x1080',
  visible: Rect.fromLTWH(0, 0, 1920, 1080),
  primary: true,
);
const _monitor = ScreenArea(
  key: 'DELL|2560x1440',
  visible: Rect.fromLTWH(1920, 0, 2560, 1440),
);

void main() {
  late AppDatabase db;
  late WindowLayoutStore store;

  setUp(() {
    db = testDatabase();
    store = WindowLayoutStore(DeviceSettingsRepository(db));
  });
  tearDown(() => db.close());

  test('restore applies the saved placement and the minimum size', () async {
    await store.save(const WindowLayoutMemory().remember(
      _monitor.key,
      const SavedWindow(Rect.fromLTWH(2000, 50, 1500, 900), maximized: true),
    ));
    final window = FakeDesktopWindow(screenList: [_laptop, _monitor]);

    final tracker = await WindowStateTracker.restore(window, store,
        maximizeNow: true);

    expect(window.minimumSize, minimumWindowSize);
    expect(window.currentBounds, const Rect.fromLTWH(2000, 50, 1500, 900));
    expect(window.calls, containsAllInOrder(['setBounds', 'maximize']));
    expect(tracker.startMaximized, isTrue);
  });

  test('restore leaves maximising to the caller when asked', () async {
    await store.save(const WindowLayoutMemory().remember(
      _laptop.key,
      const SavedWindow(Rect.fromLTWH(10, 10, 1000, 700), maximized: true),
    ));
    final window = FakeDesktopWindow(screenList: [_laptop]);
    final tracker = await WindowStateTracker.restore(window, store,
        maximizeNow: false);
    expect(window.calls, isNot(contains('maximize')));
    expect(tracker.startMaximized, isTrue);
  });

  test('saves per display, debounced, after the window moves', () async {
    final window = FakeDesktopWindow(screenList: [_laptop, _monitor]);
    final tracker = await WindowStateTracker.restore(window, store,
        maximizeNow: true, debounce: const Duration(milliseconds: 30));

    window.currentBounds = const Rect.fromLTWH(2100, 100, 1200, 800);
    window.onGeometry();
    window.onGeometry();
    expect(tracker.pendingSave, isTrue);
    expect((await store.load()).displays, isEmpty);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    await tracker.idle;

    final saved = await store.load();
    expect(saved.lastDisplay, _monitor.key);
    expect(saved.displays[_monitor.key]!.bounds,
        const Rect.fromLTWH(2100, 100, 1200, 800));
  });

  test('a maximised window keeps its normal bounds', () async {
    final window = FakeDesktopWindow(screenList: [_laptop]);
    final tracker =
        await WindowStateTracker.restore(window, store, maximizeNow: true);
    window.currentBounds = const Rect.fromLTWH(100, 100, 1000, 700);
    await tracker.save();

    window
      ..maximized = true
      ..currentBounds = _laptop.visible;
    await tracker.save();

    final saved = (await store.load()).displays[_laptop.key]!;
    expect(saved.maximized, isTrue);
    expect(saved.bounds, const Rect.fromLTWH(100, 100, 1000, 700));
  });
}
