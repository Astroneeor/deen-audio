import 'dart:ui';

import 'package:deen_audio/core/desktop/window_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

const _laptop = ScreenArea(
  key: 'eDP-1|1920x1080',
  visible: Rect.fromLTWH(0, 32, 1920, 1048),
  primary: true,
);
const _monitor = ScreenArea(
  key: 'DELL U2720Q|2560x1440',
  visible: Rect.fromLTWH(1920, 0, 2560, 1440),
);

const _min = Size(880, 560);

void main() {
  group('WindowLayoutMemory', () {
    test('round-trips through JSON', () {
      final memory = const WindowLayoutMemory()
          .remember(_monitor.key, const SavedWindow(
            Rect.fromLTWH(2000, 100, 1400, 900),
            maximized: true,
          ))
          .remember(_laptop.key,
              const SavedWindow(Rect.fromLTWH(10, 40, 1000, 700)));

      final back = WindowLayoutMemory.fromJson(memory.toJson());

      expect(back.lastDisplay, _laptop.key);
      expect(back.displays[_monitor.key]!.maximized, isTrue);
      expect(back.displays[_monitor.key]!.bounds,
          const Rect.fromLTWH(2000, 100, 1400, 900));
      expect(back.displays[_laptop.key]!.bounds,
          const Rect.fromLTWH(10, 40, 1000, 700));
    });

    test('damaged JSON gives empty memory', () {
      expect(WindowLayoutMemory.fromJson('not json').displays, isEmpty);
      expect(WindowLayoutMemory.fromJson('{"displays": 4}').displays, isEmpty);
      expect(
        WindowLayoutMemory.fromJson(
          '{"displays": {"a": {"x": "1", "y": 0, "w": 1, "h": 1}}}',
        ).displays,
        isEmpty,
      );
    });
  });

  group('resolveStartupWindow', () {
    test('nothing saved: centred default size on the primary screen', () {
      final r = resolveStartupWindow(
        const WindowLayoutMemory(),
        [_monitor, _laptop],
        minimumSize: _min,
      );
      expect(r.bounds.size, const Size(1280, 800));
      expect(r.bounds.center, _laptop.visible.center);
      expect(r.maximized, isFalse);
    });

    test('restores the last display exactly when it is still connected', () {
      final memory = const WindowLayoutMemory().remember(
        _monitor.key,
        const SavedWindow(Rect.fromLTWH(2100, 120, 1500, 1000),
            maximized: true),
      );
      final r = resolveStartupWindow(memory, [_laptop, _monitor],
          minimumSize: _min);
      expect(r.bounds, const Rect.fromLTWH(2100, 120, 1500, 1000));
      expect(r.maximized, isTrue);
    });

    test('monitor removed: uses what was saved for a connected display', () {
      final memory = const WindowLayoutMemory()
          .remember(_laptop.key,
              const SavedWindow(Rect.fromLTWH(100, 100, 1100, 700)))
          .remember(_monitor.key,
              const SavedWindow(Rect.fromLTWH(2100, 120, 1500, 1000)));
      final r = resolveStartupWindow(memory, [_laptop], minimumSize: _min);
      expect(r.bounds, const Rect.fromLTWH(100, 100, 1100, 700));
    });

    test('monitor removed and nothing saved for the rest: clamped in', () {
      final memory = const WindowLayoutMemory().remember(
        _monitor.key,
        const SavedWindow(Rect.fromLTWH(2100, 120, 2400, 1300)),
      );
      final r = resolveStartupWindow(memory, [_laptop], minimumSize: _min);
      expect(_laptop.visible.contains(r.bounds.topLeft), isTrue);
      expect(r.bounds.right, lessThanOrEqualTo(_laptop.visible.right));
      expect(r.bounds.bottom, lessThanOrEqualTo(_laptop.visible.bottom));
      expect(r.bounds.size, _laptop.visible.size);
    });

    test('off-screen saved position is pulled back onto its display', () {
      final memory = const WindowLayoutMemory().remember(
        _laptop.key,
        const SavedWindow(Rect.fromLTWH(1700, -50, 1000, 700)),
      );
      final r = resolveStartupWindow(memory, [_laptop], minimumSize: _min);
      expect(r.bounds, const Rect.fromLTWH(920, 32, 1000, 700));
    });

    test('never smaller than the minimum size', () {
      final memory = const WindowLayoutMemory().remember(
        _laptop.key,
        const SavedWindow(Rect.fromLTWH(50, 50, 300, 200)),
      );
      final r = resolveStartupWindow(memory, [_laptop], minimumSize: _min);
      expect(r.bounds.size, _min);
    });

    test('no screens reported: keeps the saved bounds', () {
      final memory = const WindowLayoutMemory().remember(
        _laptop.key,
        const SavedWindow(Rect.fromLTWH(50, 50, 1000, 700)),
      );
      final r = resolveStartupWindow(memory, const [], minimumSize: _min);
      expect(r.bounds, const Rect.fromLTWH(50, 50, 1000, 700));
    });
  });

  test('screenFor picks the screen holding most of the window', () {
    expect(
      screenFor(const Rect.fromLTWH(1800, 100, 1000, 600), [_laptop, _monitor]),
      _monitor,
    );
    expect(
      screenFor(const Rect.fromLTWH(-5000, 0, 100, 100), [_laptop, _monitor]),
      _laptop,
    );
    expect(screenFor(const Rect.fromLTWH(0, 0, 1, 1), const []), isNull);
  });
}
